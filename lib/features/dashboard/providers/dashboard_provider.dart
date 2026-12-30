import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';
import 'package:takarkuy_apk/features/recipe_book/widgets/recipe_visual.dart';

import '../data/dashboard_models.dart';

/// State beranda: memuat `/api/dashboard/summary/` dan rekomendasi resep dari `/api/recipes/`
/// (yang cocok dengan stok Pantry lebih dulu, lalu katalog acak).
class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._repo);

  final DashboardRepository _repo;

  DashboardSummary? summary;
  List<RecipeSummary> recommendedRecipes = const [];
  bool loading = false;
  String? error;

  bool recommendationsLoading = false;

  /// Terisi bila rekomendasi gagal dimuat dan belum ada yang bisa ditampilkan.
  String? recommendationsError;
  bool _disposed = false;

  bool get hasData => summary != null;

  Future<void> load({bool silent = false}) async {
    if (!silent || !hasData) {
      loading = true;
      error = null;
      _notify();
    }
    // Diminta bersamaan, tetapi ringkasan tampil tanpa menunggu rekomendasi.
    final recommendations = loadRecommendations();
    try {
      summary = await _repo.fetchSummary();
      error = null;
    } on ApiException catch (e) {
      if (!silent || !hasData) {
        error = e.message;
      }
    } finally {
      loading = false;
      _notify();
    }
    await recommendations;
  }

  /// Rekomendasi hanya pelengkap: salah satu sumber boleh gagal, dan beranda tetap tampil.
  Future<void> loadRecommendations() async {
    recommendationsLoading = true;
    recommendationsError = null;
    _notify();
    String? failure;
    Future<List<RecipeSummary>> optional(
      Future<List<RecipeSummary>> request,
    ) async {
      try {
        return await request;
      } on ApiException catch (e) {
        failure = e.message;
        return const [];
      }
    }

    final (matches, catalog) = await (
      optional(_repo.fetchPantryMatches()),
      optional(_repo.fetchCatalogRecipes()),
    ).wait;
    final picked = _pickRandomUnique(matches, catalog);
    if (picked.isNotEmpty || failure == null) {
      recommendedRecipes = picked;
    } else if (recommendedRecipes.isEmpty) {
      recommendationsError = failure;
    }
    recommendationsLoading = false;
    _notify();
  }

  /// [matches] tetap di depan sesuai urutan kecocokan; [catalog] diacak tanpa resep ganda.
  static List<RecipeSummary> _pickRandomUnique(
    List<RecipeSummary> matches,
    List<RecipeSummary> catalog,
  ) {
    final seenCodes = <String>{};
    final seenNames = <String>{};
    final fromPantry = <RecipeSummary>[];
    final withPhoto = <RecipeSummary>[];
    final withoutPhoto = <RecipeSummary>[];

    for (final item in [...matches, ...catalog]) {
      final codeKey = item.recipeCode.trim().toLowerCase();
      final nameKey = item.name.trim().toLowerCase();
      if (codeKey.isEmpty ||
          !seenCodes.add(codeKey) ||
          !seenNames.add(nameKey)) {
        continue;
      }
      if (item.stockMatch != null) {
        fromPantry.add(item);
        continue;
      }
      final visual = resolveRecipeVisual(
        recipeName: item.name,
        recipeCode: item.recipeCode,
        mealType: item.mealType,
        apiPhoto: item.photo,
      );
      if (visual.hasPhoto) {
        withPhoto.add(item);
      } else {
        withoutPhoto.add(item);
      }
    }

    final rng = math.Random();
    withPhoto.shuffle(rng);
    withoutPhoto.shuffle(rng);
    return [...fromPantry, ...withPhoto, ...withoutPhoto];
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
