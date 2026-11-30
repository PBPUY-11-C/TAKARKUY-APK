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
  Map<int, double> _manualQuantities = {};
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
  Map<int, double> get manualQuantities =>
      Map.unmodifiable(_manualQuantities);

  /// Daftar seluruh kekurangan stok dari pratinjau awal pada porsi aktif.
  List<StockIngredientAmount> get missingItems =>
      _preview?.missing ?? const [];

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
    _manualQuantities = {};
    _operationKey = _generateUuidV4();
    if (_step > 0) _step = 0;
    _notify();
  }

  void setAllowUnknownExpiry(bool value) {
    if (_allowUnknownExpiry == value) return;
    _allowUnknownExpiry = value;
    _preview = null;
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

  void setManualBatchQuantity(int batchId, double quantity) {
    if (quantity <= 0) {
      _manualQuantities = {..._manualQuantities}..remove(batchId);
    } else {
      _manualQuantities = {..._manualQuantities, batchId: quantity};
    }
    _notify();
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
      nextErrors['missing'] =
          'Centang bahan yang kurang sebagai bahan dari luar Pantry atau tambah stok terlebih dahulu.';
    }
    for (final entry in _manualQuantities.entries) {
      final batch = currentPreview.manualBatches
          .where((b) => b.batchId == entry.key)
          .firstOrNull;
      if (batch != null && entry.value > batch.quantity) {
        nextErrors['manual_${entry.key}'] =
            'Pemakaian ${batch.name} melebihi stok (${formatGrams(batch.quantity)} ${batch.unit}).';
      }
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
    if (currentPreview == null || _manualQuantities.isEmpty) return const [];
    return [
      for (final batch in currentPreview.manualBatches)
        if ((_manualQuantities[batch.batchId] ?? 0) > 0)
          {
            'batch_id': batch.batchId,
            'version': batch.version,
            'quantity': formatGrams(_manualQuantities[batch.batchId]!),
          },
    ];
  }

  static String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int start, int end) => [
      for (var i = start; i < end; i++) bytes[i].toRadixString(16).padLeft(2, '0'),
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
