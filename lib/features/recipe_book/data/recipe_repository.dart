import 'package:takarkuy_apk/core/api/api_client.dart';

import 'recipe_models.dart';

/// Pintu tunggal Modul 4 (Recipe Book & Cooking Tracker) ke endpoint `/api/recipes/...` di Django.
/// Semua kegagalan jaringan, autentikasi, atau validasi dilempar sebagai [ApiException].
class RecipeRepository {
  RecipeRepository(this._api);

  final ApiClient _api;

  static const _base = '/api/recipes/';

  /// Mencari dan memfilter katalog resep (`GET /api/recipes/`).
  Future<RecipePage> list([RecipeQuery query = const RecipeQuery()]) async {
    final data = await _api.get(query.toPath(_base));
    return RecipePage.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Mengambil detail satu resep untuk porsi tertentu (`GET /api/recipes/{code}/`).
  Future<RecipeDetail> detail(String code, {int? servings}) async {
    final encoded = Uri.encodeComponent(code);
    final query = servings != null ? '?servings=$servings' : '';
    final data = await _api.get('$_base$encoded/$query');
    return RecipeDetail.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Mengambil daftar favorit milik pengguna (`GET /api/recipes/favorites/`).
  Future<List<FavoriteRecipeItem>> listFavorites() async {
    final rows = await _api.get('${_base}favorites/') as List;
    return [
      for (final row in rows)
        FavoriteRecipeItem.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
  }

  /// Menandai (`PUT`) atau melepas (`DELETE`) favorit di `/api/recipes/favorites/<code>/`.
  Future<bool> setFavorite(String recipeCode, {required bool favorite}) async {
    final path = '${_base}favorites/${Uri.encodeComponent(recipeCode)}/';
    final data = await (favorite ? _api.put(path) : _api.delete(path));
    final map = Map<String, dynamic>.from(data as Map);
    return map['favorite'] as bool? ?? favorite;
  }
}
