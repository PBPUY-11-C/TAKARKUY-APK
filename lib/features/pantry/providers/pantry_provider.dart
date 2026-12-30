import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/utils/optimistic.dart';

import '../data/pantry_models.dart';
import '../data/pantry_repository.dart';

/// State halaman Stok Dapur: memuat, gagal, cache offline, filter, urutan, ubah, dan hapus dengan Batal.
class PantryProvider extends ChangeNotifier {
  PantryProvider(
    this._repo, {
    DateTime Function()? clock,
    this.undoWindow = const Duration(seconds: 4),
  }) : _clock = clock ?? DateTime.now;

  static const _cacheKey = 'takarkuy.pantry.items';

  final PantryRepository _repo;
  final DateTime Function() _clock; // bisa diganti di tes agar tanggal tetap
  /// Lama tombol "Batal" tersedia sebelum hapus benar-benar dikirim ke server.
  final Duration undoWindow;

  final _pending = <String, ({PantryItem item, int index, Timer timer})>{};
  List<PantryItem> _items = [];
  bool _disposed = false;

  StockFilter filter = StockFilter.all;
  StockSort sort = StockSort.expiry;

  bool loading = false;
  String? error;

  /// True bila daftar diambil dari cache karena server tidak bisa dihubungi.
  bool offline = false;

  /// Pesan gagal dari aksi terakhir (ubah/hapus/tambah ditolak), untuk ditampilkan lalu dihapus.
  String? actionError;

  PantryRepository get repository => _repo;
  DateTime get today => _clock();
  List<PantryItem> get items => List.unmodifiable(_items);

  /// Daftar yang tampil: sudah difilter dan diurutkan.
  List<PantryItem> get visible {
    final now = today;
    final rows = [
      for (final it in _items)
        if (_matches(it, filter, now)) it,
    ];
    rows.sort(sort == StockSort.name ? _byName : _byExpiry);
    return rows;
  }

  int countFor(StockFilter f) {
    final now = today;
    return _items.where((it) => _matches(it, f, now)).length;
  }

  void setFilter(StockFilter f) {
    filter = f;
    _notify();
  }

  void toggleSort() {
    sort = sort.next;
    _notify();
  }

  Future<void> load({bool silent = false}) async {
    if (!silent || _items.isEmpty) {
      loading = true;
      error = null;
      _notify();
    }
    try {
      _items = [
        for (final item in await _repo.list())
          // Sudah dihapus di layar, tetapi belum (selesai) dihapus di server.
          if (!_pending.containsKey(item.id)) item,
      ];
      offline = false;
      error = null;
      await _writeCache();
    } on ApiException catch (e) {
      // Hanya jatuh ke cache bila masalahnya koneksi; error server tetap ditampilkan.
      final cached = e.code == 'network' ? await _readCache() : null;
      if (cached != null) {
        _items = cached;
        offline = true;
      } else if (!silent || _items.isEmpty) {
        error = e.message;
      }
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Menambah bahan (struk atau manual), lalu memuat ulang. True bila berhasil.
  Future<bool> add(Map<String, dynamic> payload) async {
    try {
      await _repo.create(payload);
    } on ApiException catch (e) {
      actionError = e.message;
      _notify();
      return false;
    }
    await load();
    return true;
  }

  /// Optimistic update: layar berubah dulu, server dihubungi sesudahnya, gagal berarti dikembalikan.
  Future<bool> update(PantryItem updated) async {
    final before = _items
        .cast<PantryItem?>()
        .firstWhere((e) => e!.id == updated.id, orElse: () => null);
    if (before == null) return false;
    try {
      await optimistic(
        apply: () {
          _replace(updated);
          _notify();
        },
        rollback: () {
          _replace(before);
          _notify();
        },
        commit: () async {
          // Hasilnya membawa version baru dari server, dipakai untuk perubahan berikutnya.
          _replace(await _repo.update(updated, before: before));
          await _writeCache();
          _notify();
        },
      );
      return true;
    } on ApiException catch (e) {
      actionError = e.message;
      _notify();
      return false;
    }
  }

  /// Optimistic delete: kartu hilang sekarang, server baru dihubungi setelah [undoWindow].
  void deleteWithUndo(PantryItem item) {
    final index = _items.indexWhere((e) => e.id == item.id);
    if (index < 0) return;
    _items.removeAt(index);
    _pending[item.id] = (
      item: item,
      index: index,
      timer: Timer(undoWindow, () => _commitDelete(item.id)),
    );
    _notify();
  }

  void undoDelete(String id) {
    final pending = _pending[id];
    if (pending == null || !pending.timer.isActive) return;
    _pending.remove(id);
    pending.timer.cancel();
    _restore(pending.item, pending.index);
    _notify();
  }

  void clearActionError() => actionError = null;

  Future<void> _commitDelete(String id) async {
    final pending = _pending[id];
    if (pending == null) return;
    try {
      await _repo.delete(pending.item); // butuh version milik item
      _pending.remove(id);
      await _writeCache();
    } on ApiException catch (e) {
      _pending.remove(id);
      _restore(pending.item, pending.index);
      actionError = e.message;
      _notify();
    }
  }

  void _replace(PantryItem item) {
    final i = _items.indexWhere((e) => e.id == item.id);
    if (i >= 0) _items[i] = item;
  }

  void _restore(PantryItem item, int index) =>
      _items.insert(index.clamp(0, _items.length), item);

  static bool _matches(PantryItem it, StockFilter f, DateTime today) {
    final status = it.effectiveExpiryStatus(today);
    switch (f) {
      case StockFilter.all:
        return true;
      case StockFilter.expiringSoon:
        return status == 'soon';
      case StockFilter.expired:
        return status == 'expired';
      case StockFilter.noDate:
        return status == 'unknown';
    }
  }

  static int _byName(PantryItem a, PantryItem b) =>
      a.name.toLowerCase().compareTo(b.name.toLowerCase());

  static int _byExpiry(PantryItem a, PantryItem b) {
    final da = a.expiresOn, db = b.expiresOn;
    if (da == null && db == null) return _byName(a, b);
    if (da == null) return 1; // tanpa tanggal di paling bawah
    if (db == null) return -1;
    final c = da.compareTo(db);
    return c != 0 ? c : _byName(a, b);
  }

  Future<List<PantryItem>?> _readCache() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_cacheKey);
      if (raw == null) return null;
      return [
        for (final row in jsonDecode(raw) as List)
          PantryItem.fromJson(row as Map<String, dynamic>),
      ];
    } on Object {
      return null;
    }
  }

  Future<void> _writeCache() async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        _cacheKey,
        jsonEncode([for (final it in _items) it.toJson()]),
      );
    } on Object {
      // Abaikan bila plugin SharedPreferences tidak tersedia pada platform/tes.
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    // Hapus yang masih menunggu tetap dikirim agar tidak hilang saat halaman ditutup.
    for (final MapEntry(key: id, value: pending) in _pending.entries.toList()) {
      if (!pending.timer.isActive) continue; // sedang dikirim
      pending.timer.cancel();
      _commitDelete(id);
    }
    super.dispose();
  }
}
