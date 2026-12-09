import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/utils/operation_key.dart';
import 'package:takarkuy_apk/features/pantry/data/pantry_models.dart';
import 'package:takarkuy_apk/features/pantry/data/pantry_repository.dart';
import 'package:takarkuy_apk/features/pantry/providers/pantry_provider.dart';

const _ayam = {
  'id': 1,
  'name': 'Daging Ayam',
  'category': 'daging_seafood',
  'quantity': 620.0,
  'unit': 'g',
  'location': 'chiller',
  'estimated_expires_on': '2026-12-01',
  'days_remaining': 2,
  'expiry_status': 'soon',
  'version': 1,
};
const _bihun = {
  'id': 2,
  'name': 'Bihun',
  'category': 'beras_karbohidrat',
  'quantity': 300.0,
  'unit': 'g',
  'location': 'suhu_ruang',
  'estimated_expires_on': null,
  'days_remaining': null,
  'expiry_status': 'unknown',
  'version': 3,
};

/// Balasan `PATCH /api/pantry/items/<id>/` (bentuk sama dengan respons update web).
Map<String, dynamic> _saved({int version = 2, String expires = '2026-12-01'}) => {
  'saved': true,
  'version': version,
  'location': 'chiller',
  'estimated_expires_on': expires,
  'expiry_source': 'manual',
  'message': 'Tersimpan.',
};

/// Server palsu yang jawabannya bisa diganti di tengah tes.
class _Server {
  http.Response Function(http.Request request) reply = (_) =>
      http.Response('[]', 200);
  final requests = <http.Request>[];

  Map<String, dynamic> get lastBody =>
      jsonDecode(requests.last.body) as Map<String, dynamic>;

  PantryProvider provider() {
    final client = MockClient((request) async {
      requests.add(request);
      return reply(request);
    });
    return PantryProvider(
      PantryRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
      clock: () => DateTime(2026, 11, 29),
      undoWindow: const Duration(milliseconds: 10),
    );
  }
}

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('newOperationKey menghasilkan UUID v4 yang berbeda setiap kali', () {
    final a = newOperationKey(), b = newOperationKey();
    expect(a, matches(_uuid));
    expect(a, isNot(b));
  });

  test('load mengisi daftar dan memetakan kode backend (termasuk chiller) ke label', () async {
    final server = _Server()..reply = (_) => _json([_ayam, _bihun]);
    final provider = server.provider();

    await provider.load();

    expect(provider.items.map((e) => e.name), ['Daging Ayam', 'Bihun']);
    expect(provider.items.first.unit, 'gram (g)');
    expect(provider.items.first.quantity, 620);
    expect(provider.items.first.location, 'Kulkas');
    expect(provider.items.first.daysRemaining, 2);
    expect(provider.items.first.expiryStatus, 'soon');
    expect(provider.items.first.version, 1);
    expect(provider.items.last.expiresOn, isNull);
    expect(provider.error, isNull);
  });

  test('load gagal tanpa cache menampilkan pesan error', () async {
    final server = _Server()
      ..reply = (_) => throw http.ClientException('offline');
    final provider = server.provider();

    await provider.load();

    expect(provider.items, isEmpty);
    expect(provider.error, contains('Gagal terhubung'));
  });

  test('load gagal setelah pernah berhasil memakai cache dan menandai offline', () async {
    final server = _Server()..reply = (_) => _json([_ayam]);
    final provider = server.provider();
    await provider.load();

    server.reply = (_) => throw http.ClientException('offline');
    await provider.load();

    expect(provider.offline, isTrue);
    expect(provider.error, isNull);
    expect(provider.items.single.name, 'Daging Ayam');
    expect(provider.items.single.location, 'Kulkas');
    expect(provider.items.single.version, 1);
  });

  test('filter segera habis dan belum tahu memakai expiry_status WIB server', () async {
    final server = _Server()..reply = (_) => _json([_ayam, _bihun]);
    final provider = server.provider();
    await provider.load();

    provider.setFilter(StockFilter.expiringSoon);
    expect(provider.visible.map((e) => e.name), ['Daging Ayam']);

    provider.setFilter(StockFilter.noDate);
    expect(provider.visible.map((e) => e.name), ['Bihun']);
    expect(provider.countFor(StockFilter.all), 2);
  });

  test('update hanya mengirim field yang berubah beserta version dan operation_key', () async {
    final server = _Server()..reply = (_) => _json([_ayam]);
    final provider = server.provider();
    await provider.load();

    server.reply = (_) => _json(_saved());
    final ok = await provider.update(
      provider.items.first.edited(
        name: 'Daging Ayam',
        quantity: 500,
        unit: 'gram (g)',
        category: 'Daging & Seafood',
        location: 'Kulkas',
        expiresOn: DateTime(2026, 12, 1),
      ),
    );

    expect(ok, isTrue);
    expect(server.requests.last.method, 'PATCH');
    expect(server.requests.last.url.path, '/api/pantry/items/1/');
    expect(server.lastBody, {
      'version': 1,
      'operation_key': matches(_uuid),
      'quantity': 500.0,
    });
    expect(provider.items.first.quantity, 500);
    expect(provider.items.first.version, 2);
  });

  test('mengubah tanggal mengirim estimated_expires_on dengan mode manual', () async {
    final server = _Server()..reply = (_) => _json([_ayam]);
    final provider = server.provider();
    await provider.load();

    server.reply = (_) => _json(_saved(expires: '2026-12-10'));
    await provider.update(
      provider.items.first.edited(
        name: 'Daging Ayam',
        quantity: 620,
        unit: 'gram (g)',
        category: 'Daging & Seafood',
        location: 'Kulkas',
        expiresOn: DateTime(2026, 12, 10),
      ),
    );

    expect(server.lastBody['estimated_expires_on'], '2026-12-10');
    expect(server.lastBody['expiry_mode'], 'manual');
    expect(provider.items.first.expiresOn, DateTime(2026, 12, 10));
  });

  test('tanpa perubahan tidak ada request ke server', () async {
    final server = _Server()..reply = (_) => _json([_ayam]);
    final provider = server.provider();
    await provider.load();
    final count = server.requests.length;

    final ok = await provider.update(provider.items.first);

    expect(ok, isTrue);
    expect(server.requests.length, count);
  });

  test('update yang ditolak server mengembalikan tampilan ke nilai awal', () async {
    final server = _Server()..reply = (_) => _json([_ayam]);
    final provider = server.provider();
    await provider.load();

    server.reply = (_) =>
        _json({'error': 'Jumlah tidak valid', 'code': 'invalid'}, 400);
    final ok = await provider.update(
      provider.items.first.edited(
        name: 'Ayam Goreng',
        quantity: 1,
        unit: 'gram (g)',
        category: 'Daging & Seafood',
        location: 'Kulkas',
        expiresOn: DateTime(2026, 12, 1),
      ),
    );

    expect(ok, isFalse);
    expect(provider.items.first.name, 'Daging Ayam');
    expect(provider.items.first.quantity, 620);
    expect(provider.actionError, 'Jumlah tidak valid');
  });

  test('tambah bahan mengirim source, items, dan operation_key lalu memuat ulang', () async {
    final server = _Server()..reply = (_) => _json([_ayam]);
    final provider = server.provider();

    server.reply = (request) => request.method == 'POST'
        ? _json({
            'saved': 1,
            'ids': [1],
          }, 201)
        : _json([_ayam]);
    final ok = await provider.add({
      'source': 'manual',
      'items': [
        {
          'name': 'Daging Ayam',
          'category': 'daging_seafood',
          'quantity': 620.0,
          'unit': 'g',
        },
      ],
    });

    expect(ok, isTrue);
    final post = server.requests.firstWhere((r) => r.method == 'POST');
    final body = jsonDecode(post.body) as Map<String, dynamic>;
    expect(post.url.path, '/api/pantry/items/');
    expect(body['source'], 'manual');
    expect(body['operation_key'], matches(_uuid));
    expect((body['items'] as List).single['name'], 'Daging Ayam');
    expect(provider.items.single.name, 'Daging Ayam');
  });

  test('hapus langsung menghilangkan kartu, lalu dikirim dengan version setelah jeda', () async {
    final server = _Server()..reply = (_) => _json([_ayam, _bihun]);
    final provider = server.provider();
    await provider.load();

    server.reply = (_) => _json({'deleted': true});
    provider.deleteWithUndo(provider.items.first);
    expect(provider.items.map((e) => e.name), ['Bihun']);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(server.requests.last.method, 'DELETE');
    expect(server.requests.last.url.path, '/api/pantry/items/1/');
    expect(server.lastBody, {'version': 1, 'operation_key': matches(_uuid)});
  });

  test('Batal mengembalikan bahan tanpa menghubungi server', () async {
    final server = _Server()..reply = (_) => _json([_ayam, _bihun]);
    final provider = server.provider();
    await provider.load();
    final count = server.requests.length;

    provider.deleteWithUndo(provider.items.first);
    provider.undoDelete('1');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(provider.items.map((e) => e.name), ['Daging Ayam', 'Bihun']);
    expect(server.requests.length, count);
  });

  test('loadMovements membaca riwayat pergerakan stok dari server', () async {
    final server = _Server()
      ..reply = (request) {
        expect(request.url.path, '/api/pantry/items/1/movements/');
        return _json({
          'movements': [
            {
              'kind': 'Masuk',
              'before': '0.000000',
              'after': '620.000000',
              'created_at': '2026-11-29T08:00:00Z',
              'snapshot': <String, dynamic>{},
            },
          ],
        });
      };
    final provider = server.provider();

    final rows = await provider.loadMovements('1');
    expect(rows.single.kind, 'Masuk');
    expect(rows.single.before, '0');
    expect(rows.single.after, '620');
  });

  test('loadRecipeMatches mengirim servings dan mem-parse hasil ide menu', () async {
    final server = _Server()
      ..reply = (request) {
        expect(request.url.path, '/api/pantry/recipes/');
        expect(request.url.queryParameters['servings'], '4');
        return _json({
          'servings': 4,
          'recipes': [
            {
              'recipe_code': 'RCP-AYAM',
              'name': 'Sop Ayam',
              'complete': true,
              'max_servings': 4,
              'soon': true,
              'coverage': 1.0,
              'available': 3,
              'missing_ingredients': 0,
              'missing': const [],
              'unknown_expiry': false,
            },
          ],
        });
      };
    final provider = server.provider();

    final recipes = await provider.loadRecipeMatches(servings: 4);
    expect(recipes.single.recipeCode, 'RCP-AYAM');
    expect(recipes.single.complete, isTrue);
    expect(recipes.single.coveragePercent, 100);
  });

  test('scanReceipt mengirim multipart field image ke /api/pantry/receipt/scan/', () async {
    final server = _Server()
      ..reply = (request) {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/pantry/receipt/scan/');
        expect(request.headers['content-type'], contains('multipart/form-data'));
        expect(latin1.decode(request.bodyBytes), contains('name="image"'));
        return _json({
          'items': [
            {
              'raw': 'TEMPE PAPAN 2',
              'name': 'Tempe',
              'quantity': 2,
              'unit': 'papan',
              'ingredient_code': 'TEMPE',
              'method': 'gemini',
            },
          ],
          'ai_usage': const [],
        });
      };
    final provider = server.provider();

    final items = await provider.repository.scanReceipt(
      bytes: const [137, 80, 78, 71],
      filename: 'struk.png',
      contentType: 'image/png',
    );
    expect(items.single.name, 'Tempe');
    expect(items.single.unit, 'papan');
    expect(items.single.ingredientCode, 'TEMPE');
  });
}
