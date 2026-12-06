import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_repository.dart';
import 'package:takarkuy_apk/features/recipe_book/providers/cook_tracker_provider.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('alur 3 langkah memvalidasi kekurangan stok lalu mencatat Sudah Masak dan catatan baru', () async {
    Map<String, dynamic>? cookPayload;
    Map<String, dynamic>? notePayload;

    final client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (request.url.path == '/api/recipes/cook/preview/') {
        return _json({
          'name': 'Tumis Kangkung',
          'ingredients': [
            {
              'ingredient_code': 'ING-KANGKUNG',
              'name': 'Kangkung Segar',
              'grams': '300.0',
              'tracked': true,
            },
          ],
          'nutrition': {'calories': '250.0'},
          'complete': false,
          'external_ingredients': [],
          'missing': [
            {'ingredient_code': 'ING-KANGKUNG', 'grams': '300.0'},
          ],
          'batches': [],
          'manual_batches': [],
        });
      }
      if (request.url.path == '/api/recipes/cook/') {
        cookPayload = body;
        return _json({
          'history_id': 77,
          'name': 'Tumis Kangkung',
          'consumed': [],
          'external_ingredients': body['external_ingredients'] ?? [],
        }, 201);
      }
      if (request.url.path == '/api/recipes/notes/') {
        notePayload = body;
        return _json({'saved': true});
      }
      return _json({});
    });

    final provider = CookTrackerProvider(
      RecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
      recipeCode: 'RCP-01',
      recipeName: 'Tumis Kangkung',
      initialServings: 2,
    );

    expect(provider.step, 0);
    final previewOk = await provider.runPreview();
    expect(previewOk, isTrue);
    expect(provider.step, 1);
    expect(provider.allShortagesResolved, isFalse);

    // Belum mencentang bahan luar Pantry -> ditahan oleh validasi client-side.
    expect(provider.proceedToConfirmation(), isFalse);
    expect(provider.validationErrors['missing'], isNotEmpty);

    // Centang bahan yang kurang -> lanjut ke langkah konfirmasi.
    provider.selectAllMissingAsExternal();
    provider.setNoteDraft('Masak api besar supaya tetap hijau.');
    expect(provider.proceedToConfirmation(), isTrue);
    expect(provider.step, 2);

    final cookOk = await provider.submitCook();
    expect(cookOk, isTrue);
    expect(provider.result?.historyId, 77);
    expect(cookPayload?['operation_key'], provider.operationKey);
    expect(cookPayload?['external_ingredients'], [
      {'ingredient_code': 'ING-KANGKUNG', 'grams': '300.0'},
    ]);
    expect(notePayload, {
      'recipe_code': 'RCP-01',
      'content': 'Masak api besar supaya tetap hijau.',
    });
  });

  test(
    'mengubah porsi mereset langkah kembali ke 0 dan memperbarui operationKey',
    () async {
      final client = MockClient(
        (_) async => _json({
          'name': 'Omelet Sayur',
          'ingredients': [],
          'nutrition': {},
          'complete': true,
          'external_ingredients': [],
          'missing': [],
          'batches': [],
          'manual_batches': [],
        }),
      );

      final provider = CookTrackerProvider(
        RecipeRepository(
          ApiClient(client: client, baseUrl: 'https://api.test'),
        ),
        recipeCode: 'RCP-02',
        recipeName: 'Omelet Sayur',
        initialServings: 2,
      );

      final firstKey = provider.operationKey;
      await provider.runPreview();
      expect(provider.step, 1);

      provider.setServings(4);
      expect(provider.step, 0);
      expect(provider.preview, isNull);
      expect(provider.operationKey, isNot(firstKey));
    },
  );

  test('manual_batches mengirim grams_per_unit wajib dan harus diterapkan ulang sebelum konfirmasi', () async {
    final previewBodies = <Map<String, dynamic>>[];
    Map<String, dynamic>? cookBody;
    final client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (request.url.path == '/api/recipes/cook/preview/') {
        previewBodies.add(body);
        final manualApplied = body['manual'] != null;
        return _json({
          'name': 'Sayur Asem',
          'ingredients': [],
          'nutrition': {},
          'complete': manualApplied,
          'external_ingredients': [],
          'missing': manualApplied
              ? []
              : [
                  {'ingredient_code': 'ING-LABU', 'grams': '150.000000'},
                ],
          'batches': [],
          'manual_batches': [
            {
              'batch_id': 31,
              'version': 4,
              'name': 'Labu Siam',
              'quantity': '2.000000',
              'unit': 'buah',
            },
          ],
        });
      }
      cookBody = body;
      return _json({
        'history_id': 5,
        'name': 'Sayur Asem',
        'consumed': [],
      }, 201);
    });

    final provider = CookTrackerProvider(
      RecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
      recipeCode: 'RCP-03',
      recipeName: 'Sayur Asem',
    );
    await provider.runPreview();
    expect(previewBodies.single.containsKey('manual'), isFalse);

    provider.setManualQuantity(31, '1,5');
    // Berat per unit belum diisi -> ditahan validasi.
    expect(provider.proceedToConfirmation(), isFalse);
    expect(provider.validationErrors['manual_31'], contains('Berat per buah'));

    provider.setManualGramsPerUnit(31, '100');
    // Isian manual berubah sejak pemeriksaan terakhir -> wajib Terapkan dulu.
    expect(provider.proceedToConfirmation(), isFalse);
    expect(provider.validationErrors['manual'], isNotNull);

    expect(await provider.runPreview(), isTrue);
    expect(previewBodies.last['manual'], [
      {
        'batch_id': 31,
        'version': 4,
        'quantity': '1.5',
        'grams_per_unit': '100',
      },
    ]);
    expect(provider.manualQuantities[31], '1.5');
    expect(provider.proceedToConfirmation(), isTrue);

    expect(await provider.submitCook(), isTrue);
    expect(cookBody?['manual'], [
      {
        'batch_id': 31,
        'version': 4,
        'quantity': '1.5',
        'grams_per_unit': '100',
      },
    ]);
  });

  test('pemakaian manual melebihi stok batch ditolak di client', () async {
    final client = MockClient(
      (_) async => _json({
        'complete': true,
        'manual_batches': [
          {
            'batch_id': 7,
            'version': 1,
            'name': 'Tahu',
            'quantity': '3',
            'unit': 'papan',
          },
        ],
      }),
    );
    final provider = CookTrackerProvider(
      RecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
      recipeCode: 'RCP-04',
      recipeName: 'Tahu Goreng',
    );
    await provider.runPreview();
    provider.setManualQuantity(7, '4');
    provider.setManualGramsPerUnit(7, '150');
    expect(provider.proceedToConfirmation(), isFalse);
    expect(provider.validationErrors['manual_7'], contains('melebihi stok'));
  });
}
