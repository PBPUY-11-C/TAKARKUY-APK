import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';

import '../data/plan_models.dart';
import '../data/planner_repository.dart';

/// State halaman hasil rencana: memuat detail, menyimpan judul dan tanggal, menghapus,
/// menandai sudah dimasak, ganti menu (alternatives -> preview -> apply), serta simpan belanja ke pantry.
class PlanDetailProvider extends ChangeNotifier {
  PlanDetailProvider(
    this._repo, {
    required this.planId,
  });

  static const maxTitle = 100;

  final PlannerRepository _repo;
  bool _disposed = false;

  /// Bisa berganti setelah draft disimpan atau pratinjau diterapkan.
  String planId;

  PlanDetail? plan;
  bool loading = false;
  String? error;
  bool busy = false;

  /// Slot yang sedang diproses tombol "Sudah dimasak" / "Batal masak".
  int? cookingSlotId;

  /// True saat mengirim daftar belanjaan ke Dapurku (Pantry).
  bool addingToPantry = false;

  /// Pesan gagal dari aksi simpan, hapus, masak, ganti menu, atau masuk pantry.
  String? saveError;

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      plan = await _repo.detail(planId);
    } on ApiException catch (e) {
      error = e.message;
    }
    loading = false;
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

  /// Menandai satu menu sudah dimasak dan menyegarkan detail rencana.
  Future<CookMealResult?> cookMeal(PlanMeal meal) async {
    final slotId = meal.slotId;
    if (slotId == null || cookingSlotId != null) return null;
    cookingSlotId = slotId;
    saveError = null;
    _notify();
    try {
      final result = await _repo.cookMeal(slotId, recipeCode: meal.recipeCode);
      plan = await _repo.detail(planId);
      return result;
    } on ApiException catch (e) {
      saveError = e.message;
      return null;
    } finally {
      cookingSlotId = null;
      _notify();
    }
  }

  /// Membatalkan status sudah dimasak di hari yang sama dan menyegarkan detail rencana.
  Future<bool> undoCookMeal(PlanMeal meal) async {
    final slotId = meal.slotId;
    if (slotId == null || cookingSlotId != null) return false;
    cookingSlotId = slotId;
    saveError = null;
    _notify();
    try {
      await _repo.undoCookMeal(slotId);
      plan = await _repo.detail(planId);
      return true;
    } on ApiException catch (e) {
      saveError = e.message;
      return false;
    } finally {
      cookingSlotId = null;
      _notify();
    }
  }

  /// Mengambil daftar alternatif resep pengganti untuk slot [day]/[meal].
  Future<PlanAlternatives> loadAlternatives({required int day, required String meal}) {
    final id = plan?.summary.id ?? planId;
    return _repo.alternatives(id, day: day, meal: meal);
  }

  /// Meminta pratinjau penggantian slot [day]/[meal] ke [recipeCode].
  Future<PlanSwapPreview> previewSwap({
    required int version,
    required int day,
    required String meal,
    required String recipeCode,
  }) {
    final id = plan?.summary.id ?? planId;
    return _repo.previewReplace(
      id,
      version: version,
      day: day,
      meal: meal,
      recipeCode: recipeCode,
    );
  }

  /// Menerapkan pratinjau penggantian menu dan memperbarui rencana aktif.
  Future<bool> applySwapPreview(String previewId, {int? newBudget}) {
    return _run(() async {
      final updated = await _repo.applyPreview(previewId, newBudget: newBudget);
      plan = updated;
      planId = updated.summary.id;
    });
  }

  /// Memasukkan daftar item belanjaan terpilih ke Dapurku (Pantry).
  Future<int?> addPurchasesToPantry(List<ShoppingItem> items) async {
    final current = plan;
    if (current == null || addingToPantry) return null;
    final payload = [
      for (final item in items)
        if (item.ingredientCode.isNotEmpty && item.gramsToAdd > 0 && !item.addedToPantry)
          (ingredientCode: item.ingredientCode, grams: item.gramsToAdd),
    ];
    if (payload.isEmpty) {
      saveError = 'Pilih minimal satu bahan belanjaan dulu, ya.';
      _notify();
      return null;
    }
    addingToPantry = true;
    saveError = null;
    _notify();
    try {
      final count = await _repo.addPurchasesToPantry(
        current.summary.id,
        version: current.summary.version,
        items: payload,
      );
      plan = await _repo.detail(planId);
      return count;
    } on ApiException catch (e) {
      saveError = e.message;
      return null;
    } finally {
      addingToPantry = false;
      _notify();
    }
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
