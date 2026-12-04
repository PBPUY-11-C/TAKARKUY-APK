import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_repository.dart';

RecipeRepository _makeRepo(
  Future<http.Response> Function(http.Request request) handler,
) {
  final api = ApiClient(
    client: MockClient(handler),
    baseUrl: 'https://example.test',
  )..token = 'token-alena';
  return RecipeRepository(api);
}

http.Response _jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  group('RecipeRepository', () {
    test('list mengirim filter query dan header Authorization Token', () async {
      late http.Request captured;
      final repo = _makeRepo((request) async {
        captured = request;
        return _jsonResponse({
          'count': 1,
          'page': 1,
          'has_next': false,
          'servings': 2,
          'results': [
            {
              'recipe_code': 'RCP-01',
              'name': 'Tumis Kangkung',
              'meal_type': 'makan_siang',
              'guidance': true,
              'cost': 15000,
            },
          ],
        });
      });

      final page = await repo.list(
        const RecipeQuery(
          query: 'kangkung',
          meal: 'makan_siang',
          favoritesOnly: true,
        ),
      );

      expect(captured.method, 'GET');
      expect(captured.headers['Authorization'], 'Token token-alena');
      expect(captured.url.path, '/api/recipes/');
      expect(captured.url.queryParameters, {
        'q': 'kangkung',
        'meal': 'makan_siang',
        'favorites': '1',
      });
      expect(page.results.single.name, 'Tumis Kangkung');
    });

    test('detail menyertakan kode resep dan parameter servings', () async {
      late Uri capturedUrl;
      final repo = _makeRepo((request) async {
        capturedUrl = request.url;
        return _jsonResponse({
          'recipe_code': 'RCP-MDL-0790',
          'name': 'Asam Padeh Ikan Tongkol',
          'meal_type': 'makan_siang',
          'servings': 4,
          'cost': 52000,
          'ingredients': [],
          'nutrition': {'calories': '800.0'},
          'complete': true,
          'unknown_expiry': false,
          'guidance': true,
          'steps': ['Masak hingga matang.'],
          'favorite': true,
          'note': null,
        });
      });

      final detail = await repo.detail('RCP-MDL-0790', servings: 4);
      expect(capturedUrl.path, '/api/recipes/RCP-MDL-0790/');
      expect(capturedUrl.queryParameters['servings'], '4');
      expect(detail.servings, 4);
      expect(detail.favorite, isTrue);
    });

    test('listFavorites dan setFavorite mengelola status favorit', () async {
      final calls = <(String, String, String)>[];
      final repo = _makeRepo((request) async {
        calls.add((request.method, request.url.path, request.body));
        if (request.method == 'GET') {
          return _jsonResponse([
            {
              'recipe_code': 'RCP-01',
              'name': 'Tumis Kangkung',
              'available': true,
              'created_at': '2026-11-29T18:41:45+07:00',
            },
          ]);
        }
        return _jsonResponse({'favorite': true});
      });

      final toggled = await repo.setFavorite('RCP-01', favorite: true);
      final favorites = await repo.listFavorites();

      expect(toggled, isTrue);
      expect(favorites.single.recipeCode, 'RCP-01');
      expect(jsonDecode(calls.first.$3), {
        'recipe_code': 'RCP-01',
        'favorite': true,
      });
    });

    test('saveNote menyimpan isi catatan dan mengembalikan null saat dihapus', () async {
      final repo = _makeRepo((request) async {
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        final content = payload['content'] as String;
        if (content.isEmpty) {
          return _jsonResponse({'saved': false});
        }
        return _jsonResponse({
          'saved': true,
          'updated_at': '2026-11-29T11:39:00Z',
        });
      });

      final saved = await repo.saveNote('RCP-01', '  Kurangi garam sedikit.  ');
      expect(saved, isNotNull);
      expect(saved!.content, 'Kurangi garam sedikit.');

      final deleted = await repo.saveNote('RCP-01', '   ');
      expect(deleted, isNull);
    });

    test('previewCook dan submitCook mengirim external_ingredients dan operation_key', () async {
      late Map<String, dynamic> previewBody;
      late Map<String, dynamic> cookBody;
      final repo = _makeRepo((request) async {
        final decoded = jsonDecode(request.body) as Map<String, dynamic>;
        if (request.url.path.endsWith('/preview/')) {
          previewBody = decoded;
          return _jsonResponse({
            'name': 'Tumis Kangkung',
            'ingredients': [],
            'nutrition': {},
            'complete': true,
            'external_ingredients': decoded['external_ingredients'] ?? [],
            'missing': [],
            'batches': [],
            'manual_batches': [],
          });
        }
        cookBody = decoded;
        return _jsonResponse({
          'history_id': 42,
          'name': 'Tumis Kangkung',
          'consumed': [
            {'batch_id': 1},
          ],
          'external_ingredients': decoded['external_ingredients'] ?? [],
        }, 201);
      });

      const external = [
        StockIngredientAmount(ingredientCode: 'ING-KANGKUNG', grams: 250),
      ];
      final preview = await repo.previewCook(
        recipeCode: 'RCP-01',
        servings: 2,
        externalIngredients: external,
      );
      final result = await repo.submitCook(
        recipeCode: 'RCP-01',
        servings: 2,
        operationKey: '11111111-1111-4111-8111-111111111111',
        allowUnknownExpiry: true,
        externalIngredients: external,
      );

      expect(preview.complete, isTrue);
      expect(previewBody['external_ingredients'], [
        {'ingredient_code': 'ING-KANGKUNG', 'grams': '250'},
      ]);
      expect(cookBody['operation_key'], '11111111-1111-4111-8111-111111111111');
      expect(cookBody['allow_unknown_expiry'], isTrue);
      expect(result.historyId, 42);
      expect(result.consumedCount, 1);
    });

    test('listHistory dan error 409 diteruskan sebagai ApiException', () async {
      final repo = _makeRepo((request) async {
        if (request.url.path.endsWith('/history/')) {
          return _jsonResponse({
            'count': 1,
            'page': 2,
            'has_next': false,
            'week_count': 4,
            'results': [],
          });
        }
        return _jsonResponse({
          'error': 'Stok terkonversi yang belum kedaluwarsa tidak cukup.',
          'code': 'insufficient_stock',
        }, 409);
      });

      final history = await repo.listHistory(page: 2);
      expect(history.page, 2);
      expect(history.weekCount, 4);

      expect(
        () => repo.submitCook(
          recipeCode: 'RCP-01',
          servings: 2,
          operationKey: 'uuid-1',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('Stok terkonversi'),
          ),
        ),
      );
    });
  });
}
