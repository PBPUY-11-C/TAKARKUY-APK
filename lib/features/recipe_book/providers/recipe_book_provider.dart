import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';

import '../data/recipe_models.dart';
import '../data/recipe_repository.dart';

/// State utama halaman Buku Resep: pencarian berfilter, daftar favorit dengan
/// sinkronisasi dari Detail Resep, riwayat masak mingguan, serta fallback cache offline.
class RecipeBookProvider extends ChangeNotifier {
  RecipeBookProvider(this._repo);

  static const _catalogCacheKey = 'takarkuy.recipes.catalog';
  static const _favoritesCacheKey = 'takarkuy.recipes.favorites';
  static const _historyCacheKey = 'takarkuy.recipes.history';

  final RecipeRepository _repo;

  RecipeQuery _query = const RecipeQuery();
  List<RecipeSummary> _recipes = [];
  List<FavoriteRecipeItem> _favoriteItems = [];
  Set<String> _favoriteCodes = {};
  CookingHistoryPage? _history;
  bool _disposed = false;

  bool loading = false;
  bool loadingMore = false;
  bool historyLoading = false;
  bool historyLoadingMore = false;
  bool offline = false;
  String? error;
  String? actionError;

  int totalCount = 0;
  int currentPage = 1;
  bool hasNext = false;
  int activeServings = 2;

  RecipeQuery get query => _query;
  List<RecipeSummary> get recipes => List.unmodifiable(_recipes);
  List<FavoriteRecipeItem> get favoriteItems =>
      List.unmodifiable(_favoriteItems);
  Set<String> get favoriteCodes => Set.unmodifiable(_favoriteCodes);
  CookingHistoryPage? get history => _history;

  bool isFavorite(String recipeCode) => _favoriteCodes.contains(recipeCode);

  void clearActionError() => actionError = null;

  /// Memuat katalog awal sekaligus menyinkronkan daftar favorit dan riwayat masak.
  Future<void> loadInitial() async {
    await Future.wait([loadRecipes(), loadFavorites(), loadHistory()]);
  }

  /// Memuat ulang daftar resep berdasarkan [_query] mulai halaman pertama.
  Future<void> loadRecipes({RecipeQuery? newQuery}) async {
    if (newQuery != null) {
      _query = newQuery.copyWith(page: 1);
    } else {
      _query = _query.copyWith(page: 1);
    }
    loading = true;
    error = null;
    _notify();

    try {
      final page = await _repo.list(_query);
      final shuffled = List<RecipeSummary>.from(page.results)
        ..shuffle(Random());
      _recipes = shuffled;
      totalCount = page.count;
      currentPage = page.page;
      hasNext = page.hasNext;
      activeServings = page.servings;
      offline = false;
      if (_isDefaultCatalogQuery(_query)) {
        await _writeCatalogCache(page);
      }
    } on ApiException catch (e) {
      final cached = e.code == 'network' ? await _readCatalogCache() : null;
      if (cached != null) {
        final filtered = _filterCachedRecipes(cached.results, _query);
        _recipes = filtered;
        totalCount = filtered.length;
        currentPage = 1;
        hasNext = false;
        activeServings = _query.servings ?? cached.servings;
        offline = true;
      } else {
        error = e.message;
      }
    }
    loading = false;
    _notify();
  }

  /// Memperbarui kata kunci pencarian (dipanggil dari `Debouncer` pada layar).
  Future<void> setSearchQuery(String text) {
    if (text.trim() == _query.query.trim()) return Future.value();
    return loadRecipes(newQuery: _query.copyWith(query: text));
  }

  /// Mengubah filter kategori waktu makan (`semua`, `sarapan`, `makan_siang`, `makan_malam`).
  Future<void> setMealFilter(String? meal) {
    final normalized = (meal == null || meal == 'semua') ? null : meal;
    if (normalized == _query.meal) return Future.value();
    return loadRecipes(
      newQuery: normalized == null
          ? _query.copyWith(clearMeal: true)
          : _query.copyWith(meal: normalized),
    );
  }

  /// Mengaktifkan atau mematikan filter hanya resep favorit.
  Future<void> setFavoritesOnly(bool enabled) {
    if (enabled == _query.favoritesOnly) return Future.value();
    return loadRecipes(newQuery: _query.copyWith(favoritesOnly: enabled));
  }

  /// Mengaktifkan atau mematikan filter hanya resep berpanduan lengkap.
  Future<void> setGuidanceOnly(bool enabled) {
    if (enabled == _query.guidanceOnly) return Future.value();
    return loadRecipes(newQuery: _query.copyWith(guidanceOnly: enabled));
  }

  /// Mengatur filter kecocokan stok Pantry (`complete`, `soon`, `best`, atau `null`).
  Future<void> setStockFilter(String? stock) {
    if (stock == _query.stock) return Future.value();
    return loadRecipes(
      newQuery: (stock == null || stock.isEmpty)
          ? _query.copyWith(clearStock: true)
          : _query.copyWith(stock: stock),
    );
  }

  /// Mengatur batas maksimum estimasi harga (`null` untuk menghapus batas).
  Future<void> setMaxPrice(int? maxPrice) {
    if (maxPrice == _query.maxPrice) return Future.value();
    return loadRecipes(
      newQuery: (maxPrice == null || maxPrice <= 0)
          ? _query.copyWith(clearMaxPrice: true)
          : _query.copyWith(maxPrice: maxPrice),
    );
  }

  /// Mereset semua filter pencarian kembali ke katalog awal.
  Future<void> resetFilters() => loadRecipes(newQuery: const RecipeQuery());

  /// Memuat batch berikutnya (default ~20 resep) agar tetap ringan dan tidak lag.
  Future<void> loadNextBatch({int batchSize = 20}) async {
    if (loading || loadingMore || !hasNext || offline) return;
    loadingMore = true;
    _notify();
    final existingCodes = {for (final r in _recipes) r.recipeCode};
    final added = <RecipeSummary>[];
    var guard = 0;
    try {
      while (hasNext && added.length < batchSize && guard < 5) {
        guard++;
        final nextQuery = _query.copyWith(page: currentPage + 1);
        final page = await _repo.list(nextQuery);
        for (final item in page.results) {
          if (existingCodes.add(item.recipeCode)) {
            added.add(item);
          }
        }
        currentPage = page.page;
        hasNext = page.hasNext;
        totalCount = page.count;
        _query = nextQuery;
      }
      if (added.isNotEmpty) {
        added.shuffle(Random());
        _recipes = [..._recipes, ...added];
      }
    } on ApiException catch (e) {
      if (added.isNotEmpty) {
        _recipes = [..._recipes, ...added];
      }
      actionError = e.message;
    }
    loadingMore = false;
    _notify();
  }

  /// Memuat semua halaman resep yang tersisa sekaligus.
  Future<void> loadAllRemaining() async {
    if (loading || loadingMore || !hasNext || offline) return;
    loadingMore = true;
    _notify();
    final existingCodes = {for (final r in _recipes) r.recipeCode};
    final added = <RecipeSummary>[];
    var guard = 0;
    try {
      while (hasNext && guard < 25) {
        guard++;
        final nextQuery = _query.copyWith(page: currentPage + 1);
        final page = await _repo.list(nextQuery);
        for (final item in page.results) {
          if (existingCodes.add(item.recipeCode)) {
            added.add(item);
          }
        }
        currentPage = page.page;
        hasNext = page.hasNext;
        totalCount = page.count;
        _query = nextQuery;
      }
      if (added.isNotEmpty) {
        added.shuffle(Random());
        _recipes = [..._recipes, ...added];
      }
    } on ApiException catch (e) {
      if (added.isNotEmpty) {
        _recipes = [..._recipes, ...added];
      }
      actionError = e.message;
    }
    loadingMore = false;
    _notify();
  }

  /// Memuat halaman berikutnya untuk daftar resep panjang.
  Future<void> loadMore() async {
    if (loading || loadingMore || !hasNext || offline) return;
    loadingMore = true;
    _notify();
    final nextQuery = _query.copyWith(page: currentPage + 1);
    try {
      final page = await _repo.list(nextQuery);
      final existingCodes = {for (final r in _recipes) r.recipeCode};
      _recipes = [
        ..._recipes,
        for (final item in page.results)
          if (!existingCodes.contains(item.recipeCode)) item,
      ];
      currentPage = page.page;
      hasNext = page.hasNext;
      totalCount = page.count;
      _query = nextQuery;
    } on ApiException catch (e) {
      actionError = e.message;
    }
    loadingMore = false;
    _notify();
  }

  /// Memuat daftar favorit pengguna dengan fallback cache saat offline.
  Future<void> loadFavorites() async {
    try {
      final items = await _repo.listFavorites();
      _favoriteItems = items;
      _favoriteCodes = {for (final item in items) item.recipeCode};
      // Favorit bisa dilepas di halaman detail (rute tanpa callback): rapikan daftar filter Favorit.
      if (_query.favoritesOnly) {
        _recipes = _recipes
            .where((item) => _favoriteCodes.contains(item.recipeCode))
            .toList();
      }
      await _writeFavoritesCache(items);
      _notify();
    } on ApiException catch (e) {
      if (e.code == 'network') {
        final cached = await _readFavoritesCache();
        if (cached != null) {
          _favoriteItems = cached;
          _favoriteCodes = {for (final item in cached) item.recipeCode};
          _notify();
        }
      }
    }
  }

  /// Memuat riwayat "Sudah Masak" pengguna dengan fallback cache saat offline.
  Future<void> loadHistory() async {
    historyLoading = true;
    _notify();
    try {
      final page = await _repo.listHistory();
      _history = page;
      await _writeHistoryCache(page);
    } on ApiException catch (e) {
      if (e.code == 'network') {
        final cached = await _readHistoryCache();
        if (cached != null) _history = cached;
      }
    }
    historyLoading = false;
    _notify();
  }

  /// Memuat halaman riwayat berikutnya ("Muat lebih banyak") selama `has_next` masih true.
  Future<void> loadMoreHistory() async {
    final current = _history;
    if (current == null || !current.hasNext || historyLoadingMore) return;
    historyLoadingMore = true;
    _notify();
    try {
      final next = await _repo.listHistory(page: current.page + 1);
      _history = CookingHistoryPage(
        count: next.count,
        page: next.page,
        hasNext: next.hasNext,
        weekCount: next.weekCount,
        results: [...current.results, ...next.results],
      );
    } on ApiException catch (e) {
      actionError = e.message;
    }
    historyLoadingMore = false;
    _notify();
  }

  /// Sinkronisasi status favorit yang diubah dari layar Detail Resep tanpa panggilan ulang.
  void syncFavoriteState(
    String recipeCode, {
    required bool favorite,
    String? recipeName,
  }) {
    if (favorite) {
      _favoriteCodes.add(recipeCode);
      if (!_favoriteItems.any((item) => item.recipeCode == recipeCode)) {
        _favoriteItems = [
          FavoriteRecipeItem(
            recipeCode: recipeCode,
            name: recipeName ?? recipeCode,
            available: true,
            createdAt: DateTime.now(),
          ),
          ..._favoriteItems,
        ];
      }
    } else {
      _favoriteCodes.remove(recipeCode);
      _favoriteItems = _favoriteItems
          .where((item) => item.recipeCode != recipeCode)
          .toList();
      if (_query.favoritesOnly) {
        _recipes = _recipes
            .where((item) => item.recipeCode != recipeCode)
            .toList();
      }
    }
    _notify();
  }

  bool _isDefaultCatalogQuery(RecipeQuery q) =>
      q.query.trim().isEmpty &&
      (q.meal == null || q.meal == 'semua') &&
      !q.favoritesOnly &&
      !q.guidanceOnly &&
      q.maxPrice == null &&
      q.stock == null &&
      q.page == 1;

  List<RecipeSummary> _filterCachedRecipes(
    List<RecipeSummary> items,
    RecipeQuery q,
  ) {
    final keyword = q.query.trim().toLowerCase();
    return items.where((recipe) {
      if (keyword.isNotEmpty && !recipe.name.toLowerCase().contains(keyword)) {
        return false;
      }
      if (q.meal != null && q.meal != 'semua' && recipe.mealType != q.meal) {
        return false;
      }
      if (q.favoritesOnly && !_favoriteCodes.contains(recipe.recipeCode)) {
        return false;
      }
      if (q.guidanceOnly && !recipe.guidance) {
        return false;
      }
      if (q.maxPrice != null &&
          (recipe.cost == null || recipe.cost! > q.maxPrice!)) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _writeCatalogCache(RecipePage page) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_catalogCacheKey, jsonEncode(page.toJson()));
  }

  Future<RecipePage?> _readCatalogCache() async {
    final raw = (await SharedPreferences.getInstance()).getString(
      _catalogCacheKey,
    );
    if (raw == null) return null;
    return RecipePage.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }

  Future<void> _writeFavoritesCache(List<FavoriteRecipeItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _favoritesCacheKey,
      jsonEncode([for (final item in items) item.toJson()]),
    );
  }

  Future<List<FavoriteRecipeItem>?> _readFavoritesCache() async {
    final raw = (await SharedPreferences.getInstance()).getString(
      _favoritesCacheKey,
    );
    if (raw == null) return null;
    return [
      for (final row in jsonDecode(raw) as List)
        FavoriteRecipeItem.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
  }

  Future<void> _writeHistoryCache(CookingHistoryPage page) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyCacheKey, jsonEncode(page.toJson()));
  }

  Future<CookingHistoryPage?> _readHistoryCache() async {
    final raw = (await SharedPreferences.getInstance()).getString(
      _historyCacheKey,
    );
    if (raw == null) return null;
    return CookingHistoryPage.fromJson(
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
