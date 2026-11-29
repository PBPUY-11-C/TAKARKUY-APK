import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_repository.dart';
import 'package:takarkuy_apk/features/recipe_book/providers/recipe_book_provider.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final catalogPage1 = {
    'count': 2,
    'page': 1,
    'has_next': true,
    'servings': 2,
    'results': [
      {
        'recipe_code': 'RCP-01',
        'name': 'Tumis Kangkung',
        'meal_type': 'makan_siang',
        'guidance': true,
        'cost': 15000,
      },
      {
        'recipe_code': 'RCP-02',
        'name': 'Omelet Sayur',
        'meal_type': 'sarapan',
        'guidance': true,
        'cost': 12000,
      },
    ],
  };

  test('loadInitial menyimpan cache dan beralih ke mode offline saat jaringan putus', () async {
    var networkDown = false;
    final client = MockClient((request) async {
      if (networkDown) {
        throw http.ClientException('Offline');
      }
      if (request.url.path == '/api/recipes/favorites/') {
        return _json([
          {'recipe_code': 'RCP-01', 'name': 'Tumis Kangkung', 'available': true},
        ]);
      }
      if (request.url.path == '/api/recipes/history/') {
        return _json({
          'count': 1,
          'page': 1,
          'has_next': false,
          'week_count': 2,
          'results': [],
        });
      }
      return _json(catalogPage1);
    });

    final provider = RecipeBookProvider(
      RecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
    );

    await provider.loadInitial();
    expect(provider.recipes, hasLength(2));
    expect(provider.isFavorite('RCP-01'), isTrue);
    expect(provider.history?.weekCount, 2);
    expect(provider.offline, isFalse);

    // Simulasikan koneksi terputus lalu filter waktu makan secara offline.
    networkDown = true;
    await provider.setMealFilter('sarapan');

    expect(provider.offline, isTrue);
    expect(provider.error, isNull);
    expect(provider.recipes.map((r) => r.recipeCode), ['RCP-02']);
  });

  test('toggleFavorite memperbarui UI secara optimistic dan rollback bila server menolak', () async {
    final completer = Completer<http.Response>();
    final client = MockClient((request) {
      if (request.url.path == '/api/recipes/favorites/' &&
          request.method == 'POST') {
        return completer.future;
      }
      return Future.value(_json(catalogPage1));
    });

    final provider = RecipeBookProvider(
      RecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
    );
    await provider.loadRecipes();

    final future = provider.toggleFavorite('RCP-01', recipeName: 'Tumis Kangkung');
    // Sebelum server menjawab, status favorit sudah langsung aktif.
    expect(provider.isFavorite('RCP-01'), isTrue);

    // Server menolak -> otomatis rollback dan mengisi actionError.
    completer.complete(
      _json({'error': 'Resep tidak sesuai alergi.'}, 400),
    );
    final finalState = await future;
    expect(finalState, isFalse);
    expect(provider.isFavorite('RCP-01'), isFalse);
    expect(provider.actionError, 'Resep tidak sesuai alergi.');
  });

  test('loadMore menambahkan halaman kedua tanpa duplikasi', () async {
    final client = MockClient((request) async {
      final page = request.url.queryParameters['page'] ?? '1';
      if (page == '2') {
        return _json({
          'count': 3,
          'page': 2,
          'has_next': false,
          'servings': 2,
          'results': [
            {
              'recipe_code': 'RCP-02',
              'name': 'Omelet Sayur',
              'meal_type': 'sarapan',
              'guidance': true,
              'cost': 12000,
            },
            {
              'recipe_code': 'RCP-03',
              'name': 'Sayur Bening Bayam',
              'meal_type': 'makan_malam',
              'guidance': true,
              'cost': 10000,
            },
          ],
        });
      }
      return _json(catalogPage1);
    });

    final provider = RecipeBookProvider(
      RecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
    );
    await provider.loadRecipes();
    await provider.loadMore();

    expect(provider.currentPage, 2);
    expect(provider.hasNext, isFalse);
    expect(provider.recipes.map((r) => r.recipeCode), [
      'RCP-01',
      'RCP-02',
      'RCP-03',
    ]);
  });
}
