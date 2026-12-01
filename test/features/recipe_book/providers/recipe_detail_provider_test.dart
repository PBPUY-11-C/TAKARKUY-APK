import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_repository.dart';
import 'package:takarkuy_apk/features/recipe_book/providers/recipe_detail_provider.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final baseDetailJson = {
    'recipe_code': 'RCP-01',
    'name': 'Asam Padeh Ikan Tongkol',
    'meal_type': 'makan_siang',
    'servings': 2,
    'cost': 26000,
    'ingredients': [
      {
        'ingredient_code': 'ING-IKAN',
        'name': 'Ikan Tongkol',
        'grams': '500.0',
        'tracked': true,
        'missing': '100.0',
      },
    ],
    'nutrition': {
      'calories': '600.0',
      'protein': '70.0',
      'carbs': '60.0',
      'fat': '8.0',
    },
    'complete': false,
    'unknown_expiry': false,
    'guidance': true,
    'steps': ['Cuci ikan.', 'Masak bumbu hingga matang.'],
    'favorite': false,
    'note': {
      'content': 'Catatan lama.',
      'updated_at': '2026-11-29T10:00:00Z',
    },
  };

  test('load memakai cache dan updateServings menghitung skala lokal saat offline', () async {
    var offlineMode = false;
    final client = MockClient((request) async {
      if (offlineMode) throw http.ClientException('Offline');
      return _json(baseDetailJson);
    });

    final provider = RecipeDetailProvider(
      RecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
      recipeCode: 'RCP-01',
    );

    await provider.load();
    expect(provider.detail?.servings, 2);
    expect(provider.offline, isFalse);

    offlineMode = true;
    await provider.updateServings(4);

    expect(provider.offline, isTrue);
    expect(provider.detail?.servings, 4);
    expect(provider.detail?.cost, 52000);
    expect(provider.detail?.ingredients.single.grams, 1000.0);
    expect(provider.detail?.nutrition.calories, 1200.0);
  });

  testWidgets(
    'deleteNoteWithUndo bisa dibatalkan sebelum dikirim, atau terkirim sesudah jendela habis',
    (tester) async {
      final postBodies = <Map<String, dynamic>>[];
      final client = MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.path == '/api/recipes/notes/') {
          postBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
          return _json({'saved': false});
        }
        return _json(baseDetailJson);
      });

      final provider = RecipeDetailProvider(
        RecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
        recipeCode: 'RCP-01',
      );

      await tester.runAsync(provider.load);
      expect(provider.detail?.note?.content, 'Catatan lama.');

      // Hapus lalu tekan Batal dalam 2 detik -> tidak jadi dikirim ke server.
      provider.deleteNoteWithUndo();
      expect(provider.detail?.note, isNull);
      await tester.pump(const Duration(seconds: 2));
      provider.undoDeleteNote();
      expect(provider.detail?.note?.content, 'Catatan lama.');
      await tester.pump(RecipeDetailProvider.undoWindow * 2);
      expect(postBodies, isEmpty);

      // Hapus dan biarkan lewat 4 detik -> dikirim ke server.
      provider.deleteNoteWithUndo();
      await tester.pump(RecipeDetailProvider.undoWindow);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      expect(postBodies, [
        {'recipe_code': 'RCP-01', 'content': ''},
      ]);
    },
  );

  test('saveNote menolak catatan di atas 2000 karakter dan toggleFavorite memicu callback', () async {
    String? syncedCode;
    bool? syncedFav;
    final client = MockClient((request) async {
      if (request.url.path == '/api/recipes/favorites/') {
        return _json({'favorite': true});
      }
      return _json(baseDetailJson);
    });

    final provider = RecipeDetailProvider(
      RecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
      recipeCode: 'RCP-01',
      onFavoriteChanged: (code, fav, _) {
        syncedCode = code;
        syncedFav = fav;
      },
    );
    await provider.load();

    final ok = await provider.saveNote('a' * 2001);
    expect(ok, isFalse);
    expect(provider.actionError, contains('2000'));

    final toggled = await provider.toggleFavorite();
    expect(toggled, isTrue);
    expect(syncedCode, 'RCP-01');
    expect(syncedFav, isTrue);
  });
}
