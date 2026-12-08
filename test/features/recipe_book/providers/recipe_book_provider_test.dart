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
          {
            'recipe_code': 'RCP-01',
            'name': 'Tumis Kangkung',
            'available': true,
          },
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
    expect(
      provider.recipes.map((r) => r.recipeCode),
      unorderedEquals(['RCP-01', 'RCP-02', 'RCP-03']),
    );
  });

  test(
    'loadMoreHistory menambahkan halaman riwayat berikutnya via has_next',
    () async {
      final requestedPages = <String?>[];
      Map<String, dynamic> historyRow(int id) => {
        'id': id,
        'recipe_code': 'RCP-0$id',
        'recipe_name': 'Masakan $id',
        'servings': 2,
        'cooked_at': '2026-11-2${id}T12:00:00+07:00',
        'used_ingredients': [],
        'external_ingredients': [],
      };
      final client = MockClient((request) async {
        final page = request.url.queryParameters['page'];
        requestedPages.add(page);
        return _json(
          page == '2'
              ? {
                  'count': 3,
                  'page': 2,
                  'has_next': false,
                  'week_count': 3,
                  'results': [historyRow(3)],
                }
              : {
                  'count': 3,
                  'page': 1,
                  'has_next': true,
                  'week_count': 3,
                  'results': [historyRow(1), historyRow(2)],
                },
        );
      });
      final provider = RecipeBookProvider(
        RecipeRepository(
          ApiClient(client: client, baseUrl: 'https://api.test'),
        ),
      );

      await provider.loadHistory();
      expect(provider.history?.hasNext, isTrue);

      await provider.loadMoreHistory();
      expect(requestedPages, [null, '2']);
      expect(provider.history?.results.map((r) => r.id), [1, 2, 3]);
      expect(provider.history?.page, 2);
      expect(provider.history?.hasNext, isFalse);

      // Tidak ada halaman lagi -> tidak memanggil server.
      await provider.loadMoreHistory();
      expect(requestedPages, hasLength(2));
    },
  );

  test('loadFavorites membuang resep yang dilepas favoritnya dari daftar filter Favorit', () async {
    var favorites = [
      {'recipe_code': 'RCP-01', 'name': 'Tumis Kangkung', 'available': true},
      {'recipe_code': 'RCP-02', 'name': 'Omelet Sayur', 'available': true},
    ];
    final client = MockClient((request) async {
      if (request.url.path == '/api/recipes/favorites/') {
        return _json(favorites);
      }
      return _json(catalogPage1);
    });
    final provider = RecipeBookProvider(
      RecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
    );
    await provider.setFavoritesOnly(true);
    await provider.loadFavorites();
    expect(provider.recipes, hasLength(2));

    // Favorit RCP-02 dilepas dari halaman detail (rute go_router tanpa callback).
    favorites = [favorites.first];
    await provider.loadFavorites();
    expect(provider.recipes.map((r) => r.recipeCode), ['RCP-01']);
  });
}
