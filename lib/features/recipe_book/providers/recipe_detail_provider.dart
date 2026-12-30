import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/utils/optimistic.dart';

import '../data/recipe_models.dart';
import '../data/recipe_repository.dart';

/// State halaman Detail Resep: memuat detail & porsi dinamis (1–10), cache offline
/// per resep, dan optimistic toggle favorit.
class RecipeDetailProvider extends ChangeNotifier {
  RecipeDetailProvider(
    this._repo, {
    required this.recipeCode,
    this.onFavoriteChanged,
  });

  final RecipeRepository _repo;
  final String recipeCode;
  final void Function(String code, bool favorite, String name)?
  onFavoriteChanged;

  RecipeDetail? _detail;
  bool _disposed = false;

  bool loading = false;
  bool changingServings = false;
  bool _togglingFavorite = false;
  bool offline = false;
  String? error;
  String? actionError;

  RecipeDetail? get detail => _detail;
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
      actionError = 'Porsi harus 1–10.';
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
    // Dua ketukan cepat mengirim simpan dan hapus bersamaan; urutan sampainya tidak pasti.
    if (_togglingFavorite) return current.favorite;
    _togglingFavorite = true;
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
    } finally {
      _togglingFavorite = false;
    }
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
    super.dispose();
  }
}
