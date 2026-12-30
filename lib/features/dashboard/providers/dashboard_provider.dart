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
  bool _disposed = false;

  bool get hasData => summary != null;

  Future<void> load({bool silent = false}) async {
    if (!silent || !hasData) {
      loading = true;
      error = null;
      _notify();
    }
    try {
      // Diminta bersamaan dengan ringkasan; ignore() karena tidak ditunggu bila ringkasan gagal.
      final recommendations = (
        _optional(_repo.fetchPantryMatches()),
        _optional(_repo.fetchCatalogRecipes()),
      ).wait..ignore();
      summary = await _repo.fetchSummary();
      error = null;
      final (matches, catalog) = await recommendations;
      recommendedRecipes = _pickRandomUnique(matches, catalog);
    } on ApiException catch (e) {
      if (!silent || !hasData) {
        error = e.message;
      }
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Rekomendasi hanya pelengkap: kegagalannya dicatat di log, beranda tetap tampil.
  static Future<List<RecipeSummary>> _optional(
    Future<List<RecipeSummary>> request,
  ) async {
    try {
      return await request;
    } on ApiException catch (e) {
      debugPrint('Rekomendasi resep gagal dimuat (${e.code}): ${e.message}');
      return const [];
    }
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
