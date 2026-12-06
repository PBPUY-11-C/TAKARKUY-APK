import 'package:flutter/foundation.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';

import '../data/my_recipe.dart';

/// State daftar Resep Saya: memuat, gagal, serta tambah, ubah, dan hapus ke server.
class MyRecipesProvider extends ChangeNotifier {
  MyRecipesProvider(this._repo);

  final MyRecipeRepository _repo;
  List<MyRecipe> _recipes = [];
  bool _disposed = false;

  bool loading = false;
  String? error;

  List<MyRecipe> get recipes => List.unmodifiable(_recipes);

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      _recipes = await _repo.list();
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Menyimpan resep baru; ApiException (termasuk `fields` per kolom) diteruskan ke form.
  Future<MyRecipe> create(MyRecipeInput input) async {
    final saved = await _repo.create(input);
    _recipes = [saved, ..._recipes];
    _notify();
    return saved;
  }

  /// Mengubah resep; yang baru diubah naik ke paling atas, sama dengan urutan di server.
  Future<MyRecipe> update(int id, MyRecipeInput input) async {
    final saved = await _repo.update(id, input);
    _recipes = [saved, for (final recipe in _recipes) if (recipe.id != id) recipe];
    _notify();
    return saved;
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    _recipes = [for (final recipe in _recipes) if (recipe.id != id) recipe];
    _notify();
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