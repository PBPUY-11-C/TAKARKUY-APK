import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/utils/operation_key.dart';

import 'pantry_models.dart';

/// Pintu Pantry ke API Django `/api/pantry/`; semua kegagalan dilempar sebagai ApiException.
class PantryRepository {
  PantryRepository(this._api);

  final ApiClient _api;

  static const _base = '/api/pantry/items/';

  Future<List<PantryItem>> list() async {
    final data = await _api.get(_base);
    // TODO: cocokkan dengan bungkus respons di view daftar (list polos, atau {"items"/"results": [...]}).
    final rows = data is Map ? (data['items'] ?? data['results'] ?? const []) as List : data as List;
    return [for (final row in rows) PantryItem.fromJson(row as Map<String, dynamic>)];
  }

  /// Menambah bahan: {source, items: [...]}. Server menambahkan sendiri `operation_key`
  /// yang kita buat di sini supaya request yang terkirim dua kali tidak menyimpan dua kali.
  Future<void> create(Map<String, dynamic> payload) =>
      _api.post(_base, {...payload, 'operation_key': newOperationKey()});

  /// Mengubah bahan. Hanya field yang berbeda dari [before] yang dikirim; tanpa perubahan, tidak ada request.
  /// Balasan server (version baru dkk.) digabung ke [item].
  Future<PantryItem> update(PantryItem item, {required PantryItem before}) async {
    final body = item.updateBody(before);
    if (body.isEmpty) return item;
    final res = await _api.post('$_base${item.id}/update/', {
      'version': before.version,
      'operation_key': newOperationKey(),
      ...body,
    }) as Map<String, dynamic>;
    return item.withSaved(res);
  }

  Future<void> delete(PantryItem item) => _api.post('$_base${item.id}/delete/', {
        'version': item.version,
        'operation_key': newOperationKey(),
      });
}