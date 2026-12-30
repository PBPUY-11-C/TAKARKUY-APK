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
    expect(provider.favoriteCodes, contains('RCP-01'));
    expect(provider.offline, isFalse);

    // Simulasikan koneksi terputus lalu filter waktu makan secara offline.
    networkDown = true;
    await provider.setMealFilter('sarapan');

    expect(provider.offline, isTrue);
    expect(provider.error, isNull);
    expect(provider.recipes.map((r) => r.recipeCode), ['RCP-02']);
  });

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

  test('balasan filter lama yang datang terlambat tidak menimpa filter baru', () async {
    final gates = <String?, Completer<void>>{};
    final client = MockClient((request) async {
      final params = request.url.queryParameters;
      final key = params['page'] ?? params['meal'];
      await (gates[key] = Completer<void>()).future;
      return _json({
        ...catalogPage1,
        'results': [
          {'recipe_code': 'RCP-$key', 'name': 'Resep $key', 'meal_type': 'sarapan'},
        ],
      });
    });
    final provider = RecipeBookProvider(
      RecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
    );
    Future<void> reply(String? key) async {
      await pumpEventQueue();
      gates[key]!.complete();
      await pumpEventQueue();
    }

    provider.setMealFilter('sarapan');
    provider.setMealFilter('makan_siang');
    await reply('makan_siang');
    await reply('sarapan');
    expect(provider.recipes.map((r) => r.recipeCode), ['RCP-makan_siang']);

    // "Muat lagi" yang masih berjalan juga dibuang saat filter diganti.
    provider.loadNextBatch();
    provider.setMealFilter('makan_malam');
    await reply('makan_malam');
    await reply('2');
    expect(provider.recipes.map((r) => r.recipeCode), ['RCP-makan_malam']);
    expect(provider.query.meal, 'makan_malam');
    expect(provider.loadingMore, isFalse);
  });
}
