import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';

import '../data/recipe_models.dart';
import '../data/recipe_repository.dart';

/// State alur interaktif 3 langkah "Sudah Masak" (Cooking Tracker):
/// 1. Atur porsi & jalankan pratinjau stok Pantry (`previewCook`).
/// 2. Tinjau bahan terpakai & konfirmasi bahan yang kurang sebagai bahan luar Pantry.
/// 3. Konfirmasi pencatatan masak idempoten (`operation_key`) + catatan evaluasi masak opsional.
class CookTrackerProvider extends ChangeNotifier {
  CookTrackerProvider(
    this._repo, {
    required this.recipeCode,
    required this.recipeName,
    int initialServings = 2,
    String? initialNote,
  }) : _servings = initialServings.clamp(1, 10),
       _noteDraft = initialNote ?? '',
       _operationKey = _generateUuidV4();

  final RecipeRepository _repo;
  final String recipeCode;
  final String recipeName;

  int _step = 0;
  int _servings;
  bool _allowUnknownExpiry = false;
  String _noteDraft;
  String _operationKey;

  CookPreview? _preview;
  CookResult? _result;
  Set<String> _selectedExternalCodes = {};
  // Isian manual disimpan sebagai teks desimal (titik) agar dikirim tanpa pembulatan.
  Map<int, String> _manualQuantities = {};
  Map<int, String> _manualGramsPerUnit = {};
  bool _manualDirty = false;
  bool _disposed = false;

  bool loadingPreview = false;
  bool submitting = false;
  String? error;
  Map<String, String> validationErrors = {};

  int get step => _step;
  int get servings => _servings;
  bool get allowUnknownExpiry => _allowUnknownExpiry;
  String get noteDraft => _noteDraft;
  String get operationKey => _operationKey;
  CookPreview? get preview => _preview;
  CookResult? get result => _result;
  Set<String> get selectedExternalCodes =>
      Set.unmodifiable(_selectedExternalCodes);
  Map<int, String> get manualQuantities => Map.unmodifiable(_manualQuantities);
  Map<int, String> get manualGramsPerUnit =>
      Map.unmodifiable(_manualGramsPerUnit);

  /// Daftar seluruh kekurangan stok dari pratinjau awal pada porsi aktif.
  List<StockIngredientAmount> get missingItems => _preview?.missing ?? const [];

  /// True bila seluruh bahan yang kurang sudah dicentang sebagai bahan luar Pantry.
  bool get allShortagesResolved {
    final currentPreview = _preview;
    if (currentPreview == null) return false;
    if (currentPreview.complete) return true;
    return currentPreview.missing.every(
      (item) => _selectedExternalCodes.contains(item.ingredientCode),
    );
  }

  void setServings(int value) {
    if (value < 1 || value > 10) {
      validationErrors = {
        ...validationErrors,
        'servings': 'Porsi masak harus antara 1 sampai 10 porsi.',
      };
      _notify();
      return;
    }
    validationErrors = {...validationErrors}..remove('servings');
    if (_servings == value) return;
    _servings = value;
    // Perubahan porsi wajib memeriksa ulang pratinjau stok dan membuat operation_key baru.
    _preview = null;
    _selectedExternalCodes = {};
    _clearManual();
    _operationKey = _generateUuidV4();
    if (_step > 0) _step = 0;
    _notify();
  }

  void setAllowUnknownExpiry(bool value) {
    if (_allowUnknownExpiry == value) return;
    _allowUnknownExpiry = value;
    _preview = null;
    _clearManual();
    _operationKey = _generateUuidV4();
    if (_step > 0) _step = 0;
    _notify();
  }

  void setNoteDraft(String value) {
    _noteDraft = value;
    if (value.trim().length <= RecipeDetailProviderMaxNote.maxLength) {
      validationErrors = {...validationErrors}..remove('note');
    }
  }

  /// Jumlah satuan batch manual yang dipakai (mis. `1,5` buah).
  void setManualQuantity(int batchId, String text) {
    _manualQuantities = _withText(_manualQuantities, batchId, text);
    _markManualChanged();
  }

  /// Berat gram per 1 satuan batch manual (wajib dikirim sebagai `grams_per_unit`).
  void setManualGramsPerUnit(int batchId, String text) {
    _manualGramsPerUnit = _withText(_manualGramsPerUnit, batchId, text);
    _markManualChanged();
  }

  static Map<int, String> _withText(Map<int, String> map, int id, String text) {
    final value = text.trim().replaceAll(',', '.');
    return {...map}
      ..remove(id)
      ..addAll({if (value.isNotEmpty) id: value});
  }

  void _markManualChanged() {
    _manualDirty = true;
    validationErrors = {...validationErrors}
      ..removeWhere((key, _) => key.startsWith('manual'));
    _notify();
  }

  void _clearManual() {
    _manualQuantities = {};
    _manualGramsPerUnit = {};
    _manualDirty = false;
  }

  void toggleExternalIngredient(String ingredientCode) {
    final updated = Set<String>.from(_selectedExternalCodes);
    if (!updated.remove(ingredientCode)) {
      updated.add(ingredientCode);
    }
    _selectedExternalCodes = updated;
    validationErrors = {...validationErrors}..remove('missing');
    _notify();
  }

  void selectAllMissingAsExternal() {
    _selectedExternalCodes = {
      for (final item in missingItems) item.ingredientCode,
    };
    validationErrors = {...validationErrors}..remove('missing');
    _notify();
  }

  /// Langkah 1 -> Langkah 2: Meminta pratinjau pemakaian stok Pantry ke server.
  Future<bool> runPreview() async {
    if (_servings < 1 || _servings > 10) {
      validationErrors = {
        'servings': 'Porsi masak harus antara 1 sampai 10 porsi.',
      };
      _notify();
      return false;
    }
    loadingPreview = true;
    error = null;
    validationErrors = {};
    _notify();

    try {
      final fetched = await _repo.previewCook(
        recipeCode: recipeCode,
        servings: _servings,
        allowUnknownExpiry: _allowUnknownExpiry,
        manual: _buildManualPayload(),
      );
      _preview = fetched;
      _manualDirty = false;
      _selectedExternalCodes = {
        for (final ext in fetched.externalIngredients) ext.ingredientCode,
      };
      _step = 1;
      loadingPreview = false;
      _notify();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      loadingPreview = false;
      _notify();
      return false;
    }
  }

  /// Langkah 2 -> Langkah 3: Validasi ketat kekurangan stok & catatan sebelum konfirmasi akhir.
  bool proceedToConfirmation() {
    final currentPreview = _preview;
    if (currentPreview == null) {
      error = 'Jalankan pemeriksaan stok terlebih dahulu.';
      _notify();
      return false;
    }
    final nextErrors = <String, String>{};
    if (!allShortagesResolved) {
      nextErrors['missing'] = 'Centang bahan yang kurang sebagai bahan dari luar Pantry atau tambah stok terlebih dahulu.';
    }
    for (final batch in currentPreview.manualBatches) {
      final quantityText = _manualQuantities[batch.batchId];
      final weightText = _manualGramsPerUnit[batch.batchId];
      if (quantityText == null && weightText == null) continue;
      final quantity = double.tryParse(quantityText ?? '');
      final weight = double.tryParse(weightText ?? '');
      final key = 'manual_${batch.batchId}';
      if (quantity == null || quantity <= 0) {
        nextErrors[key] = 'Isi jumlah ${batch.name} yang dipakai.';
      } else if (quantity > batch.quantity) {
        nextErrors[key] =
            'Pemakaian ${batch.name} melebihi stok (${formatGrams(batch.quantity)} ${batch.unit}).';
      } else if (weight == null || weight <= 0) {
        nextErrors[key] =
            'Berat per ${batch.unit} untuk ${batch.name} wajib diisi (gram).';
      }
    }
    if (_manualDirty) {
      nextErrors['manual'] = 'Tekan "Terapkan & periksa ulang" agar pemakaian manual ikut dihitung.';
    }
    if (_noteDraft.trim().length > RecipeDetailProviderMaxNote.maxLength) {
      nextErrors['note'] =
          'Catatan pribadi maksimal ${RecipeDetailProviderMaxNote.maxLength} karakter.';
    }
    validationErrors = nextErrors;
    if (nextErrors.isNotEmpty) {
      _notify();
      return false;
    }
    _step = 2;
    error = null;
    _notify();
    return true;
  }

  void previousStep() {
    if (_step > 0) {
      _step -= 1;
      error = null;
      _notify();
    }
  }

  /// Langkah 3: Mengirim pencatatan "Sudah Masak" ke server beserta `operation_key`.
  Future<bool> submitCook({String? initialNoteBeforeEdit}) async {
    final currentPreview = _preview;
    if (currentPreview == null) return false;
    if (!allShortagesResolved) {
      validationErrors = {
        'missing': 'Masih ada kekurangan stok yang belum dikonfirmasi.',
      };
      _notify();
      return false;
    }

    submitting = true;
    error = null;
    _notify();

    final externalList = [
      for (final item in currentPreview.missing)
        if (_selectedExternalCodes.contains(item.ingredientCode)) item,
    ];

    try {
      final cookResult = await _repo.submitCook(
        recipeCode: recipeCode,
        servings: _servings,
        operationKey: _operationKey,
        allowUnknownExpiry: _allowUnknownExpiry,
        externalIngredients: externalList,
        manual: _buildManualPayload(),
      );
      _result = cookResult;

      final trimmedNote = _noteDraft.trim();
      final originalNote = (initialNoteBeforeEdit ?? '').trim();
      if (trimmedNote.isNotEmpty && trimmedNote != originalNote) {
        try {
          await _repo.saveNote(recipeCode, trimmedNote);
        } on ApiException {
          // Pencatatan masak utama sudah berhasil; kegagalan simpan catatan opsional tidak membatalkan riwayat.
        }
      }

      submitting = false;
      _notify();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      submitting = false;
      _notify();
      return false;
    }
  }

  List<Map<String, dynamic>> _buildManualPayload() {
    final currentPreview = _preview;
    if (currentPreview == null) return const [];
    bool positive(String? text) => (double.tryParse(text ?? '') ?? 0) > 0;
    return [
      for (final batch in currentPreview.manualBatches)
        if (positive(_manualQuantities[batch.batchId]) &&
            positive(_manualGramsPerUnit[batch.batchId]))
          {
            'batch_id': batch.batchId,
            'version': batch.version,
            'quantity': _manualQuantities[batch.batchId],
            'grams_per_unit': _manualGramsPerUnit[batch.batchId],
          },
    ];
  }

  static String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int start, int end) => [
      for (var i = start; i < end; i++)
        bytes[i].toRadixString(16).padLeft(2, '0'),
    ].join();
    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

abstract final class RecipeDetailProviderMaxNote {
  static const maxLength = 2000;
}
