import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/utils/optimistic.dart';

import '../data/recipe_models.dart';
import '../data/recipe_repository.dart';

/// State halaman Detail Resep: memuat detail & porsi dinamis (1–10), cache offline
/// per resep, optimistic toggle favorit, serta simpan/hapus catatan pribadi dengan Undo.
class RecipeDetailProvider extends ChangeNotifier {
  RecipeDetailProvider(
    this._repo, {
    required this.recipeCode,
    this.onFavoriteChanged,
  });

  /// Durasi jendela "Batal" saat menghapus catatan pribadi sebelum dikirim ke server.
  static const undoWindow = Duration(seconds: 4);
  static const maxNoteLength = 2000;

  final RecipeRepository _repo;
  final String recipeCode;
  final void Function(String code, bool favorite, String name)?
      onFavoriteChanged;

  RecipeDetail? _detail;
  ({RecipeNote note, Timer timer})? _pendingNoteDelete;
  bool _disposed = false;

  bool loading = false;
  bool changingServings = false;
  bool savingNote = false;
  bool offline = false;
  String? error;
  String? actionError;

  RecipeDetail? get detail => _detail;
  int get selectedServings => _detail?.servings ?? 2;
  bool get hasPendingNoteDelete => _pendingNoteDelete != null;

  String get _cacheKey => 'takarkuy.recipes.detail.$recipeCode';

  void clearActionError() => actionError = null;

  /// Memuat detail resep dari server, atau dari cache lokal bila jaringan terputus.
  Future<void> load({int? servings}) async {
    loading = true;
    error = null;
    _notify();
    try {
      final fetched = await _repo.detail(recipeCode, servings: servings);
      _detail = fetched;
      offline = false;
      await _writeCache(fetched);
    } on ApiException catch (e) {
      final cached = e.code == 'network' ? await _readCache() : null;
      if (cached != null) {
        _detail = servings != null && servings != cached.servings
            ? _scaleOfflineDetail(cached, servings)
            : cached;
        offline = true;
      } else {
        error = e.message;
      }
    }
    loading = false;
    _notify();
  }

  /// Mengubah porsi (1–10): mengambil takaran & kekurangan stok terbaru dari server,
  /// atau menghitung skala lokal bila sedang offline di dapur.
  Future<void> updateServings(int servings) async {
    if (servings < 1 || servings > 10) {
      actionError = 'Porsi harus antara 1 sampai 10 orang.';
      _notify();
      return;
    }
    final current = _detail;
    if (current != null && current.servings == servings) return;

    changingServings = true;
    _notify();
    try {
      final updated = await _repo.detail(recipeCode, servings: servings);
      _detail = updated;
      offline = false;
      await _writeCache(updated);
    } on ApiException catch (e) {
      if (e.code == 'network' && current != null) {
        _detail = _scaleOfflineDetail(current, servings);
        offline = true;
      } else {
        actionError = e.message;
      }
    }
    changingServings = false;
    _notify();
  }

  /// Optimistic toggle favorit pada detail resep.
  Future<bool> toggleFavorite() async {
    final current = _detail;
    if (current == null) return false;
    final nextFavorite = !current.favorite;
    try {
      await optimistic(
        apply: () {
          _detail = current.copyWith(favorite: nextFavorite);
          onFavoriteChanged?.call(recipeCode, nextFavorite, current.name);
          _notify();
        },
        rollback: () {
          _detail = current;
          onFavoriteChanged?.call(recipeCode, current.favorite, current.name);
          _notify();
        },
        commit: () async {
          await _repo.setFavorite(recipeCode, favorite: nextFavorite);
          if (_detail != null) await _writeCache(_detail!);
        },
      );
      return nextFavorite;
    } on ApiException catch (e) {
      actionError = e.message;
      _notify();
      return current.favorite;
    }
  }

  /// Menyimpan catatan pribadi dengan pembaruan tampilan seketika (optimistic).
  Future<bool> saveNote(String rawContent) async {
    final current = _detail;
    if (current == null) return false;
    final trimmed = rawContent.trim();
    if (trimmed.length > maxNoteLength) {
      actionError = 'Catatan pribadi maksimal $maxNoteLength karakter.';
      _notify();
      return false;
    }
    if (trimmed.isEmpty) {
      deleteNoteWithUndo();
      return true;
    }

    _cancelPendingTimerOnly();
    savingNote = true;
    final previous = current;
    final optimisticNote = RecipeNote(
      content: trimmed,
      updatedAt: DateTime.now(),
    );

    try {
      await optimistic(
        apply: () {
          _detail = current.copyWith(note: optimisticNote);
          _notify();
        },
        rollback: () {
          _detail = previous;
          _notify();
        },
        commit: () async {
          final saved = await _repo.saveNote(recipeCode, trimmed);
          _detail = current.copyWith(note: saved ?? optimisticNote);
          await _writeCache(_detail!);
        },
      );
      savingNote = false;
      _notify();
      return true;
    } on ApiException catch (e) {
      savingNote = false;
      actionError = e.message;
      _notify();
      return false;
    }
  }

  /// Menghapus catatan pribadi secara instan di layar, namun menunda pengiriman
  /// ke server selama [undoWindow] agar pengguna bisa menekan "Batal".
  void deleteNoteWithUndo() {
    final current = _detail;
    final existingNote = current?.note;
    if (current == null || existingNote == null) return;

    _cancelPendingTimerOnly();
    _detail = current.copyWith(clearNote: true);
    _pendingNoteDelete = (
      note: existingNote,
      timer: Timer(undoWindow, _commitNoteDelete),
    );
    _notify();
  }

  /// Membatalkan penghapusan catatan pribadi selama jendela Undo masih aktif.
  void undoDeleteNote() {
    final pending = _pendingNoteDelete;
    final current = _detail;
    if (pending == null || current == null) return;
    pending.timer.cancel();
    _pendingNoteDelete = null;
    _detail = current.copyWith(note: pending.note);
    _notify();
  }

  Future<void> _commitNoteDelete() async {
    final pending = _pendingNoteDelete;
    _pendingNoteDelete = null;
    if (pending == null) return;
    try {
      await _repo.saveNote(recipeCode, '');
      if (_detail != null) await _writeCache(_detail!);
    } on ApiException catch (e) {
      if (_detail != null) {
        _detail = _detail!.copyWith(note: pending.note);
      }
      actionError = e.message;
      _notify();
    }
  }

  void _cancelPendingTimerOnly() {
    _pendingNoteDelete?.timer.cancel();
    _pendingNoteDelete = null;
  }

  RecipeDetail _scaleOfflineDetail(RecipeDetail base, int targetServings) {
    final ratio = targetServings / (base.servings == 0 ? 1 : base.servings);
    return RecipeDetail(
      recipeCode: base.recipeCode,
      name: base.name,
      mealType: base.mealType,
      photo: base.photo,
      servings: targetServings,
      cost: base.cost == null ? null : (base.cost! * ratio).round(),
      ingredients: [
        for (final item in base.ingredients)
          RecipeIngredient(
            ingredientCode: item.ingredientCode,
            name: item.name,
            grams: item.grams * ratio,
            tracked: item.tracked,
            commonStaple: item.commonStaple,
            optional: item.optional,
            estimated: item.estimated,
            missingGrams: item.missingGrams * ratio,
          ),
      ],
      nutrition: RecipeNutrition(
        calories: base.nutrition.calories == null
            ? null
            : base.nutrition.calories! * ratio,
        protein: base.nutrition.protein == null
            ? null
            : base.nutrition.protein! * ratio,
        carbs: base.nutrition.carbs == null
            ? null
            : base.nutrition.carbs! * ratio,
        fat: base.nutrition.fat == null ? null : base.nutrition.fat! * ratio,
      ),
      complete: base.complete,
      unknownExpiry: base.unknownExpiry,
      guidance: base.guidance,
      steps: base.steps,
      sourceUrl: base.sourceUrl,
      favorite: base.favorite,
      note: base.note,
    );
  }

  Future<void> _writeCache(RecipeDetail data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, jsonEncode(data.toJson()));
  }

  Future<RecipeDetail?> _readCache() async {
    final raw = (await SharedPreferences.getInstance()).getString(_cacheKey);
    if (raw == null) return null;
    return RecipeDetail.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_pendingNoteDelete != null) {
      _pendingNoteDelete!.timer.cancel();
      _commitNoteDelete();
    }
    super.dispose();
  }
}
