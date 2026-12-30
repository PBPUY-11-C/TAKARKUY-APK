import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_repository.dart';
import 'package:takarkuy_apk/features/recipe_book/widgets/recipe_visual.dart';

import '../data/plan_models.dart';
import '../data/planner_repository.dart';

/// State halaman hasil rencana: memuat detail, menyimpan judul dan tanggal, serta menghapus.
class PlanDetailProvider extends ChangeNotifier {
  PlanDetailProvider(
    this._repo, {
    required this.planId,
    this.recipeRepo,
  });

  static const maxTitle = 100;

  final PlannerRepository _repo;
  final RecipeRepository? recipeRepo;
  final Map<String, RecipePhoto> _mealPhotos = {};
  bool _disposed = false;

  /// Bisa berganti setelah draft disimpan, karena server membalas rencana tersimpan dengan id baru.
  String planId;

  PlanDetail? plan;
  bool loading = false;
  String? error;
  bool busy = false;

  /// Foto dari API resep per `recipeCode`; resep yang punya foto bawaan aplikasi tidak diminta ke server.
  Map<String, RecipePhoto> get mealPhotos => Map.unmodifiable(_mealPhotos);

  /// Pesan gagal dari simpan atau hapus, ditampilkan di lembar simpan atau SnackBar.
  String? saveError;

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      plan = await _repo.detail(planId);
      if (plan != null) {
        unawaited(_loadMealPhotos(plan!));
      }
    } on ApiException catch (e) {
      error = e.message;
    }
    loading = false;
    _notify();
  }

  Future<void> _loadMealPhotos(PlanDetail loaded) async {
    final repo = recipeRepo;
    if (repo == null) return;
    final codes = <String>{};
    for (final day in loaded.schedule) {
      for (final meal in day.meals) {
        final code = meal.recipeCode.trim();
        if (code.isNotEmpty && !_mealPhotos.containsKey(code) && RecipeAssetPhotos.instance.assetFor(code) == null) {
          codes.add(code);
        }
      }
    }
    if (codes.isEmpty) return;

    var updated = false;
    await Future.wait(
      codes.map((code) async {
        try {
          final detail = await repo.detail(code);
          final photo = detail.photo;
          if (photo != null && photo.imageUrl.trim().isNotEmpty) {
            _mealPhotos[code] = photo;
            updated = true;
          }
        } catch (_) {
          // Fallback diam-diam ke visual resep bawaan jika jaringan/API gagal.
        }
      }),
    );
    if (updated) _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Menyimpan draft menjadi rencana (server bisa membalas rencana dengan id baru), atau mengubah
  /// judul dan tanggal rencana tersimpan. Judul dirapikan seperti PlanMetadataForm di web.
  Future<bool> save({required String title, DateTime? startsOn}) async {
    final current = plan;
    final clean = title.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).join(' ');
    saveError = clean.isEmpty
        ? 'Judul rencana wajib diisi.'
        : clean.length > maxTitle
            ? 'Judul maksimal $maxTitle karakter.'
            : null;
    if (current == null || saveError != null) {
      _notify();
      return false;
    }
    return _run(() async {
      plan = await _repo.save(current.summary.id, version: current.summary.version, title: clean, startsOn: startsOn);
      planId = plan!.summary.id;
    });
  }

  Future<bool> delete() async {
    final current = plan;
    if (current == null) return false;
    return _run(() => _repo.delete(current.summary.id, version: current.summary.version));
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (busy) return false; // ketuk ganda sebelum tombol sempat nonaktif
    busy = true;
    saveError = null;
    _notify();
    try {
      await action();
      return true;
    } on ApiException catch (e) {
      saveError = e.message;
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }
}
