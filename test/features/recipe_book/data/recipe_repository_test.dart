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
      expect(calls.first.$1, 'PUT');
      expect(calls.first.$2, '/api/recipes/favorites/RCP-01/');

      await repo.setFavorite('RCP-01', favorite: false);
      expect(calls.last.$1, 'DELETE');
      expect(calls.last.$2, '/api/recipes/favorites/RCP-01/');
    });
  });
}
