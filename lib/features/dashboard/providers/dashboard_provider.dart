import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';
import 'package:takarkuy_apk/features/recipe_book/widgets/recipe_visual.dart';

import '../data/dashboard_models.dart';

/// State beranda: memuat `/api/dashboard/summary/`, saran resep pantry,
/// dan katalog rekomendasi masakan dari `/api/recipes/`.
class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._repo);

  final DashboardRepository _repo;

  DashboardSummary? summary;
  List<DashboardRecipeSuggestion> suggestions = const [];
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
      final fetchedSummary = await _repo.fetchSummary();
      summary = fetchedSummary;
      error = null;
      try {
        suggestions = await _repo.fetchRecipeSuggestions(servings: 2);
      } on ApiException {
        suggestions = const [];
      }
      try {
        final rawRecipes = await _repo.fetchRecommendedRecipes(servings: 2);
        recommendedRecipes = _pickRandomUnique(rawRecipes);
      } on ApiException {
        recommendedRecipes = const [];
      }
    } on ApiException catch (e) {
      if (!silent || !hasData) {
        error = e.message;
      }
    } finally {
      loading = false;
      _notify();
    }
  }

  static List<RecipeSummary> _pickRandomUnique(List<RecipeSummary> source) {
    final seenCodes = <String>{};
    final seenNames = <String>{};
    final withPhoto = <RecipeSummary>[];
    final withoutPhoto = <RecipeSummary>[];

    for (final item in source) {
      final codeKey = item.recipeCode.trim().toLowerCase();
      final nameKey = item.name.trim().toLowerCase();
      if (codeKey.isEmpty ||
          !seenCodes.add(codeKey) ||
          !seenNames.add(nameKey)) {
        continue;
      }
      final visual = resolveRecipeVisual(
        recipeName: item.name,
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
    return [...withPhoto, ...withoutPhoto];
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
