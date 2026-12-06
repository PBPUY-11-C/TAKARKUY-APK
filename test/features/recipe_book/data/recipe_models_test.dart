import 'package:flutter_test/flutter_test.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';

void main() {
  group('Helper format dan label', () {
    test('formatGrams menghapus nol berlebih di belakang koma', () {
      expect(formatGrams(500.0), '500');
      expect(formatGrams(27.344), '27.344');
      expect(formatGrams(6.750), '6.75');
    });

    test('mealTypeLabel menerjemahkan kode waktu makan', () {
      expect(mealTypeLabel('sarapan'), 'Sarapan');
      expect(mealTypeLabel('makan_siang'), 'Makan Siang');
      expect(mealTypeLabel('makan_malam'), 'Makan Malam');
      expect(mealTypeLabel('camilan_sore'), 'Camilan Sore');
    });
  });

  group('RecipePage & RecipeSummary', () {
    test('membaca respons katalog asli dan menjaga cost null tetap null', () {
      final json = {
        'count': 273,
        'page': 1,
        'has_next': true,
        'servings': 2,
        'results': [
          {
            'recipe_code': 'RCP-MDL-0790',
            'name': 'Asam Padeh Ikan Tongkol',
            'meal_type': 'makan_siang',
            'guidance': true,
            'cost': 26500,
            'photo': {
              'image_url': 'https://example.com/ikan.jpg',
              'creator': 'Onyaso',
              'license_name': 'CC BY-SA 4.0',
              'license_url': 'https://creativecommons.org/licenses/by-sa/4.0',
            },
            'stock_match': {
              'complete': false,
              'max_servings': 1,
              'soon': true,
              'coverage': 0.75,
              'unknown_expiry': false,
              'available': [
                {
                  'ingredient_code': 'ING-IKAN',
                  'name': 'Ikan Tongkol',
                  'grams': '250',
                  'required_grams': '500',
                },
              ],
              'missing_ingredients': [
                {
                  'ingredient_code': 'ING-IKAN',
                  'name': 'Ikan Tongkol',
                  'grams': '250',
                },
              ],
            },
          },
          {
            'recipe_code': 'RCP-TANPA-HARGA',
            'name': 'Resep Tanpa Harga',
            'meal_type': 'sarapan',
            'guidance': false,
            'cost': null,
            'photo': null,
            'stock_match': null,
          },
        ],
      };

      final page = RecipePage.fromJson(json);
      expect(page.count, 273);
      expect(page.hasNext, isTrue);
      expect(page.servings, 2);
      expect(page.results, hasLength(2));

      final first = page.results.first;
      expect(first.recipeCode, 'RCP-MDL-0790');
      expect(first.mealLabel, 'Makan Siang');
      expect(first.cost, 26500);
      expect(first.photo?.creator, 'Onyaso');
      expect(first.stockMatch?.soon, isTrue);
      expect(first.stockMatch?.coverage, 0.75);
      expect(first.stockMatch?.available.single.requiredGrams, 500);

      // Aturan domain Modul 4: harga tidak tersedia tidak boleh berubah menjadi 0.
      final second = page.results[1];
      expect(second.cost, isNull);
      expect(second.photo, isNull);

      // Round-trip untuk kebutuhan cache offline SharedPreferences.
      final restored = RecipePage.fromJson(page.toJson());
      expect(restored.results.first.name, 'Asam Padeh Ikan Tongkol');
      expect(restored.results[1].cost, isNull);
    });
  });

  group('RecipeQuery', () {
    test('menyusun query string hanya untuk filter yang aktif', () {
      const empty = RecipeQuery();
      expect(empty.toPath(), '/api/recipes/');

      const active = RecipeQuery(
        query: '  tongkol pedas ',
        meal: 'makan_siang',
        favoritesOnly: true,
        guidanceOnly: true,
        maxPrice: 30000,
        stock: 'soon',
        servings: 3,
        page: 2,
        limit: 12,
      );
      final uri = Uri.parse(active.toPath());
      expect(uri.path, '/api/recipes/');
      expect(uri.queryParameters, {
        'q': 'tongkol pedas',
        'meal': 'makan_siang',
        'favorites': '1',
        'guidance': '1',
        'max_price': '30000',
        'stock': 'soon',
        'servings': '3',
        'page': '2',
        'limit': '12',
      });
    });

    test('meal bernilai semua tidak dikirim sebagai parameter meal', () {
      const query = RecipeQuery(meal: 'semua');
      expect(query.toQueryParameters().containsKey('meal'), isFalse);
    });
  });

  group('RecipeDetail, CookPreview, dan CookingHistory', () {
    test(
      'RecipeDetail memetakan bahan, gizi, langkah, catatan, dan copyWith',
      () {
        final detail = RecipeDetail.fromJson({
          'recipe_code': 'RCP-MDL-0790',
          'name': 'Asam Padeh Ikan Tongkol',
          'meal_type': 'makan_siang',
          'servings': 3,
          'cost': 39500,
          'ingredients': [
            {
              'ingredient_code': 'ING-IKAN',
              'name': 'Ikan Tongkol',
              'grams': '750.0',
              'tracked': true,
              'common_staple': false,
              'optional': false,
              'estimated': true,
              'missing': '250.0',
            },
            {
              'ingredient_code': 'ING-GARAM',
              'name': 'Garam',
              'grams': '4.5',
              'tracked': false,
              'common_staple': true,
              'optional': false,
              'estimated': true,
              'missing': '0',
            },
          ],
          'nutrition': {
            'calories': '892.8',
            'protein': '108.7',
            'carbs': '88.6',
            'fat': null,
          },
          'complete': false,
          'unknown_expiry': false,
          'guidance': true,
          'steps': ['Langkah 1', 'Langkah 2'],
          'source_url': 'https://data.mendeley.com/datasets/example',
          'favorite': false,
          'note': {
            'content': 'Tambah cabai rawit.',
            'updated_at': '2026-11-29T11:39:00Z',
          },
        });

        expect(detail.missingIngredientCount, 1);
        expect(detail.ingredients.first.hasShortage, isTrue);
        expect(detail.ingredients.first.coveredGrams, 500.0);
        expect(detail.nutrition.calories, 892.8);
        expect(detail.nutrition.fat, isNull);
        expect(detail.nutrition.hasAnyData, isTrue);
        expect(detail.note?.content, 'Tambah cabai rawit.');

        final toggled = detail.copyWith(favorite: true, clearNote: true);
        expect(toggled.favorite, isTrue);
        expect(toggled.note, isNull);

        final cached = RecipeDetail.fromJson(detail.toJson());
        expect(cached.steps, ['Langkah 1', 'Langkah 2']);
        expect(cached.note?.content, 'Tambah cabai rawit.');
      },
    );

    test(
      'CookPreview melengkapi nama bahan yang kurang dari daftar ingredients',
      () {
        final preview = CookPreview.fromJson({
          'name': 'Asam Padeh Ikan Tongkol',
          'ingredients': [
            {
              'ingredient_code': 'ING-IKAN',
              'name': 'Ikan Segar Tongkol',
              'grams': '500.0',
              'tracked': true,
            },
          ],
          'nutrition': {
            'calories': '595.2',
            'protein': '72.5',
            'carbs': '59.1',
            'fat': '8.0',
          },
          'complete': false,
          'external_ingredients': [],
          'missing': [
            {'ingredient_code': 'ING-IKAN', 'grams': '500.0'},
          ],
          'batches': [
            {
              'id': 12,
              'name': 'Bawang Merah',
              'quantity': '2',
              'unit': 'ons',
              'grams': '60.0',
              'manual': false,
            },
          ],
          'manual_batches': [],
        });

        expect(preview.missing.single.name, 'Ikan Segar Tongkol');
        // Nilai mentah server dikirim balik apa adanya, tanpa dibulatkan.
        expect(preview.missing.single.toExternalPayload(), {
          'ingredient_code': 'ING-IKAN',
          'grams': '500.0',
        });
        expect(preview.batches.single.id, 12);
      },
    );

    test('rawGrams menjaga desimal presisi tinggi dari server untuk payload & cache', () {
      final missing = StockIngredientAmount.fromJson({
        'ingredient_code': 'ING-BAWANG',
        'grams': '12.3456789012345',
      });
      expect(missing.rawGrams, '12.3456789012345');
      expect(missing.grams, closeTo(12.3456789, 1e-6));
      expect(missing.toExternalPayload(), {
        'ingredient_code': 'ING-BAWANG',
        'grams': '12.3456789012345',
      });
      final cached = StockIngredientAmount.fromJson(missing.toJson());
      expect(cached.toExternalPayload()['grams'], '12.3456789012345');

      final preview = CookPreview.fromJson({
        'ingredients': [
          {
            'ingredient_code': 'ING-BAWANG',
            'name': 'Bawang',
            'grams': '20',
            'tracked': true,
          },
        ],
        'missing': [
          {'ingredient_code': 'ING-BAWANG', 'grams': '0.000001'},
        ],
      });
      expect(preview.missing.single.name, 'Bawang');
      expect(preview.missing.single.toExternalPayload()['grams'], '0.000001');

      // Dibuat lokal tanpa nilai server: tetap diformat dari angka.
      const local = StockIngredientAmount(ingredientCode: 'ING-X', grams: 250);
      expect(local.toExternalPayload()['grams'], '250');
    });

    test('UsedIngredientRecord memetakan used_ingredients CookingHistorySerializer', () {
      final item = CookingHistoryItem.fromJson({
        'id': 3,
        'recipe_code': 'RCP-01',
        'recipe_name': 'Tumis Kangkung',
        'servings': 2,
        'planned_meal': null,
        'cooked_at': '2026-11-29T18:46:04+07:00',
        'used_ingredients': [
          {
            'name': 'Kangkung',
            'unit': 'ikat',
            'grams': '250.5',
            'quantity_before': '2',
            'quantity_after': '0.75',
          },
        ],
        'external_ingredients': [],
      });
      final used = item.usedIngredients.single;
      expect(used, isA<UsedIngredientRecord>());
      expect(used.name, 'Kangkung');
      expect(used.unit, 'ikat');
      expect(used.grams, 250.5);
      expect(used.quantityBefore, 2);
      expect(used.quantityAfter, 0.75);

      final restored = CookingHistoryItem.fromJson(item.toJson());
      expect(restored.usedIngredients.single.quantityAfter, 0.75);
      expect(restored.usedIngredients.single.unit, 'ikat');
    });

    test('CookingHistoryPage membaca riwayat dan hitungan mingguan', () {
      final page = CookingHistoryPage.fromJson({
        'count': 1,
        'page': 1,
        'has_next': false,
        'week_count': 3,
        'results': [
          {
            'id': 9,
            'recipe_code': 'RCP-MDL-0790',
            'recipe_name': 'Asam Padeh Ikan Tongkol',
            'servings': 2,
            'planned_meal': null,
            'cooked_at': '2026-11-29T18:46:04.944820+07:00',
            'used_ingredients': [],
            'external_ingredients': [
              {
                'ingredient_code': 'ING-IKAN',
                'name': 'Ikan Tongkol',
                'grams': '500',
              },
            ],
          },
        ],
      });

      expect(page.weekCount, 3);
      expect(page.results.single.recipeName, 'Asam Padeh Ikan Tongkol');
      expect(page.results.single.externalIngredients.single.grams, 500);
    });
  });
}
