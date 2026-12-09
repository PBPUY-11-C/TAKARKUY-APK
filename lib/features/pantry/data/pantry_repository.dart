import 'dart:convert';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/utils/operation_key.dart';

import 'pantry_models.dart';

/// Pintu Pantry ke API Django `/api/pantry/`; semua kegagalan dilempar sebagai ApiException.
class PantryRepository {
  PantryRepository(this._api);

  final ApiClient _api;

  static const _base = '/api/pantry/items/';

  /// Daftar stok aktif (`GET /api/pantry/items/` mengembalikan plain JSON list).
  Future<List<PantryItem>> list() async {
    final data = await _api.get(_base);
    final rows = data is List ? data : const [];
    return [
      for (final row in rows) PantryItem.fromJson(row as Map<String, dynamic>),
    ];
  }

  // Server bisa tetap menyimpan walau aplikasi sudah timeout; kirim ulang isi yang sama memakai
  // kunci yang sama agar server mengembalikan hasil lama, bukan menambah bahan dobel.
  static String? _pendingPayload;
  static String? _pendingKey;

  /// Menambah 1–30 bahan (`{source, items: [...]}`) secara idempoten dengan `operation_key`.
  Future<void> create(Map<String, dynamic> payload) async {
    final body = jsonEncode(payload);
    if (body != _pendingPayload) {
      _pendingPayload = body;
      _pendingKey = newOperationKey();
    }
    // Simpan bisa menunggu perkiraan umur simpan dari AI di server, jadi batasnya lebih longgar.
    await _api.post(_base, {
      ...payload,
      'operation_key': _pendingKey,
    }, requestTimeout: const Duration(seconds: 90));
    _pendingPayload = _pendingKey = null;
  }

  /// Mengubah bahan. Hanya field yang berbeda dari [before] yang dikirim; tanpa perubahan, tidak ada request.
  /// Balasan server (version baru dkk.) digabung ke [item].
  Future<PantryItem> update(
    PantryItem item, {
    required PantryItem before,
  }) async {
    final body = item.updateBody(before);
    if (body.isEmpty) return item;
    final res =
        await _api.patch('$_base${item.id}/', {
              'version': before.version,
              'operation_key': newOperationKey(),
              ...body,
            })
            as Map<String, dynamic>;
    return item.withSaved(res);
  }

  Future<void> delete(PantryItem item) => _api.delete('$_base${item.id}/', {
    'version': item.version,
    'operation_key': newOperationKey(),
  });

  /// Riwayat pergerakan stok (`GET /api/pantry/items/<id>/movements/`).
  Future<List<PantryMovement>> movements(String itemId) async {
    final data = await _api.get('$_base$itemId/movements/');
    final rows = data is Map && data['movements'] is List
        ? data['movements'] as List
        : const [];
    return [
      for (final row in rows)
        if (row is Map)
          PantryMovement.fromJson(Map<String, dynamic>.from(row)),
    ];
  }

  /// Ide menu dari stok pantry (`GET /api/pantry/recipes/?servings=1..10`).
  Future<List<PantryRecipeMatch>> recipeMatches({int servings = 2}) async {
    final clamped = servings.clamp(1, 10);
    final data = await _api.get('/api/pantry/recipes/?servings=$clamped');
    final rows = data is Map && data['recipes'] is List
        ? data['recipes'] as List
        : const [];
    return [
      for (final row in rows)
        if (row is Map)
          PantryRecipeMatch.fromJson(Map<String, dynamic>.from(row)),
    ];
  }

  /// Memindai foto struk belanja (`POST /api/pantry/receipt/scan/`, multipart field `image`).
  Future<List<ScannedReceiptItem>> scanReceipt({
    required List<int> bytes,
    required String filename,
    String contentType = 'image/jpeg',
  }) async {
    final data = await _api.postMultipart(
      '/api/pantry/receipt/scan/',
      fieldName: 'image',
      bytes: bytes,
      filename: filename,
      contentType: contentType,
      // OCR AI lewat GATER bisa 5–60 dtk karena antrean; server memberi batas 90 dtk.
      requestTimeout: const Duration(seconds: 100),
    );
    final rows = data is Map && data['items'] is List
        ? data['items'] as List
        : const [];
    return [
      for (final row in rows)
        if (row is Map)
          ScannedReceiptItem.fromJson(Map<String, dynamic>.from(row)),
    ];
  }
}
