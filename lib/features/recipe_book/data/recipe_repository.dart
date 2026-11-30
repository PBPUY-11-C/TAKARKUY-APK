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

  /// Menandai atau melepas tanda favorit resep (`POST /api/recipes/favorites/`).
  Future<bool> setFavorite(String recipeCode, {required bool favorite}) async {
    final data = await _api.post('${_base}favorites/', {
      'recipe_code': recipeCode,
      'favorite': favorite,
    });
    final map = Map<String, dynamic>.from(data as Map);
    return map['favorite'] as bool? ?? favorite;
  }

  /// Menyimpan atau menghapus catatan pribadi resep (`POST /api/recipes/notes/`).
  /// Mengirim `content` kosong akan menghapus catatan dan mengembalikan `null`.
  Future<RecipeNote?> saveNote(String recipeCode, String content) async {
    final trimmed = content.trim();
    final data = await _api.post('${_base}notes/', {
      'recipe_code': recipeCode,
      'content': trimmed,
    });
    final map = Map<String, dynamic>.from(data as Map);
    if (map['saved'] != true || trimmed.isEmpty) {
      return null;
    }
    return RecipeNote(
      content: trimmed,
      updatedAt: map['updated_at'] is String
          ? DateTime.tryParse(map['updated_at'] as String)
          : DateTime.now(),
    );
  }

  /// Pratinjau pemotongan stok Pantry tanpa mengubah database (`POST /api/recipes/cook/preview/`).
  Future<CookPreview> previewCook({
    required String recipeCode,
    required int servings,
    bool allowUnknownExpiry = false,
    List<StockIngredientAmount> externalIngredients = const [],
    List<Map<String, dynamic>> manual = const [],
    int? plannedMeal,
    int? version,
  }) async {
    final body = <String, dynamic>{
      'recipe_code': recipeCode,
      'servings': servings,
      if (allowUnknownExpiry) 'allow_unknown_expiry': true,
      if (externalIngredients.isNotEmpty)
        'external_ingredients': [
          for (final item in externalIngredients) item.toExternalPayload(),
        ],
      if (manual.isNotEmpty) 'manual': manual,
      'planned_meal': ?plannedMeal,
      'version': ?version,
    };
    final data = await _api.post('${_base}cook/preview/', body);
    return CookPreview.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Mencatat "Sudah Masak" dan memotong stok Pantry (`POST /api/recipes/cook/`).
  /// `operationKey` (UUID) mencegah pencatatan ganda bila jaringan tersendat.
  Future<CookResult> submitCook({
    required String recipeCode,
    required int servings,
    required String operationKey,
    bool allowUnknownExpiry = false,
    List<StockIngredientAmount> externalIngredients = const [],
    List<Map<String, dynamic>> manual = const [],
    int? plannedMeal,
    int? version,
  }) async {
    final body = <String, dynamic>{
      'recipe_code': recipeCode,
      'servings': servings,
      'operation_key': operationKey,
      if (allowUnknownExpiry) 'allow_unknown_expiry': true,
      if (externalIngredients.isNotEmpty)
        'external_ingredients': [
          for (final item in externalIngredients) item.toExternalPayload(),
        ],
      if (manual.isNotEmpty) 'manual': manual,
      'planned_meal': ?plannedMeal,
      'version': ?version,
    };
    final data = await _api.post('${_base}cook/', body);
    return CookResult.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Mengambil riwayat "Sudah Masak" beserta hitungan 7 hari terakhir (`GET /api/recipes/history/`).
  Future<CookingHistoryPage> listHistory({int page = 1}) async {
    final query = page > 1 ? '?page=$page' : '';
    final data = await _api.get('${_base}history/$query');
    return CookingHistoryPage.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
