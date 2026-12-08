import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';
import 'package:takarkuy_apk/features/recipe_book/screens/cooking_mode_page.dart';
import 'package:takarkuy_apk/features/recipe_book/screens/recipe_detail_page.dart';
import 'package:takarkuy_apk/features/recipe_book/widgets/cook_tracker_sheet.dart';
import 'package:takarkuy_apk/features/recipe_book/widgets/cooking_timer_ring.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _sampleDetail() => {
  'recipe_code': 'RCP-MDL-0790',
  'name': 'Asam Padeh Ikan Tongkol',
  'meal_type': 'makan_siang',
  'servings': 2,
  'cost': 26500,
  'ingredients': [
    {
      'ingredient_code': 'ING-IKAN',
      'name': 'Ikan Tongkol Segar',
      'grams': '500.0',
      'tracked': true,
      'missing': '500.0',
    },
  ],
  'nutrition': {'calories': '595.2', 'protein': '72.5'},
  'complete': false,
  'unknown_expiry': false,
  'guidance': true,
  'steps': [
    'Lumuri potongan ikan dengan sedikit garam.',
    'Masak dengan api sedang selama 20 menit hingga kuah menyusut.',
  ],
  'favorite': false,
  'note': null,
};

Widget _wrapWithApi(MockClient client, Widget child) {
  final api = ApiClient(client: client, baseUrl: 'https://api.test')
    ..token = 'token-alena';
  return Provider<ApiClient>.value(
    value: api,
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1080, 2400);
    view.devicePixelRatio = 3;
  });

  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.reset();
  });

  test('extractMinutesFromStep membaca angka menit tunggal maupun rentang', () {
    expect(
      extractMinutesFromStep('Masak dengan api sedang selama 20 menit.'),
      20,
    );
    expect(extractMinutesFromStep('Rebus bayam 1-2 menit saja.'), 2);
    expect(extractMinutesFromStep('Aduk rata lalu angkat.'), isNull);
  });

  testWidgets(
    'Detail Resep tidak lagi menampilkan tombol Mode Masak, dan CookingModePage tetap berfungsi bila dibuka langsung',
    (tester) async {
      final client = MockClient((request) async => _json(_sampleDetail()));

      await tester.pumpWidget(
        _wrapWithApi(
          client,
          const RecipeDetailPage(recipeCode: 'RCP-MDL-0790'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mode Masak'), findsNothing);
      expect(find.text('Sudah Masak'), findsNothing);

      var finished = false;
      final detail = RecipeDetail.fromJson(_sampleDetail());
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CookingModePage(
            detail: detail,
            onFinishToCookTracker: () => finished = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CookingModePage), findsOneWidget);
      expect(find.text('Langkah 1 dari 2'), findsOneWidget);
      expect(find.text('05:00'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(find.text('Langkah 2 dari 2'), findsOneWidget);
      expect(find.text('Terdeteksi 20 menit dari langkah ini'), findsOneWidget);
      expect(find.text('20:00'), findsOneWidget);

      await tester.ensureVisible(find.text('Mulai Timer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mulai Timer'));
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('19:57'), findsOneWidget);

      await tester.ensureVisible(find.text('Jeda Timer'));
      await tester.tap(find.text('Jeda Timer'));
      await tester.pump();
      expect(find.text('Timer dijeda'), findsOneWidget);

      await tester.tap(find.text('Selesai & Catat'));
      await tester.pumpAndSettle();
      expect(finished, isTrue);
    },
  );

  testWidgets(
    'Form 3-langkah Sudah Masak memvalidasi bahan kurang lalu mengirim konfirmasi masak ber-UUID',
    (tester) async {
      Map<String, dynamic>? submittedCook;
      final client = MockClient((request) async {
        if (request.url.path == '/api/recipes/cook/preview/') {
          return _json({
            'name': 'Asam Padeh Ikan Tongkol',
            'ingredients': [
              {
                'ingredient_code': 'ING-IKAN',
                'name': 'Ikan Tongkol Segar',
                'grams': '500.0',
                'tracked': true,
              },
            ],
            'nutrition': {'calories': '595.2'},
            'complete': false,
            'external_ingredients': [],
            'missing': [
              {'ingredient_code': 'ING-IKAN', 'grams': '500.0'},
            ],
            'batches': [],
            'manual_batches': [],
          });
        }
        if (request.url.path == '/api/recipes/cook/') {
          submittedCook = jsonDecode(request.body) as Map<String, dynamic>;
          return _json({
            'history_id': 88,
            'name': 'Asam Padeh Ikan Tongkol',
            'consumed': [],
            'external_ingredients': submittedCook!['external_ingredients'],
          }, 201);
        }
        return _json(_sampleDetail());
      });

      final detail = RecipeDetail.fromJson(_sampleDetail());
      CookResult? result;
      await tester.pumpWidget(
        _wrapWithApi(
          client,
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showCookTrackerSheet(context, detail: detail);
                },
                child: const Text('Buka Catat Masak'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Buka lembar Sudah Masak langsung.
      await tester.tap(find.text('Buka Catat Masak'));
      await tester.pumpAndSettle();

      // Langkah 1 -> Langkah 2: Periksa Pemakaian Stok.
      await tester.tap(find.text('Periksa Pemakaian Stok'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Bahan Kurang di Pantry'), findsOneWidget);

      // Klik Lanjut Konfirmasi sebelum mencentang bahan kurang -> ditahan validasi.
      await tester.tap(find.text('Lanjut Konfirmasi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Centang bahan yang kurang'), findsOneWidget);

      // Tandai semua kekurangan sebagai bahan luar Pantry -> Lanjut ke Langkah 3.
      await tester.tap(find.text('Tandai semua dari luar Pantry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut Konfirmasi'));
      await tester.pumpAndSettle();

      expect(find.text('Ringkasan Pencatatan Masak'), findsOneWidget);

      // Konfirmasi Masak.
      await tester.tap(find.text('Konfirmasi Masak'));
      await tester.pumpAndSettle();

      expect(submittedCook, isNotNull);
      expect((submittedCook!['operation_key'] as String).length, 36);
      expect(submittedCook!['external_ingredients'], [
        {'ingredient_code': 'ING-IKAN', 'grams': '500.0'},
      ]);
      expect(result?.name, 'Asam Padeh Ikan Tongkol');
    },
  );

  testWidgets(
    'Langkah 2 menampilkan input batch manual dan mengirim grams_per_unit saat diterapkan',
    (tester) async {
      final previewBodies = <Map<String, dynamic>>[];
      final client = MockClient((request) async {
        if (request.url.path == '/api/recipes/cook/preview/') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          previewBodies.add(body);
          return _json({
            'name': 'Asam Padeh Ikan Tongkol',
            'complete': body['manual'] != null,
            'missing': body['manual'] != null
                ? []
                : [
                    {'ingredient_code': 'ING-IKAN', 'grams': '500.0'},
                  ],
            'batches': [],
            'manual_batches': [
              {
                'batch_id': 31,
                'version': 2,
                'name': 'Ikan Tongkol Ekor',
                'quantity': '3.000000',
                'unit': 'buah',
              },
            ],
          });
        }
        return _json(_sampleDetail());
      });

      final detail = RecipeDetail.fromJson(_sampleDetail());
      await tester.pumpWidget(
        _wrapWithApi(
          client,
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showCookTrackerSheet(context, detail: detail),
                child: const Text('Buka Catat Masak'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka Catat Masak'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Periksa Pemakaian Stok'));
      await tester.pumpAndSettle();

      expect(find.text('Ikan Tongkol Ekor'), findsOneWidget);
      expect(find.textContaining('Stok: 3 buah'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Jumlah dipakai (buah)'),
        '2',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Berat per buah (g)'),
        '250',
      );
      await tester.ensureVisible(find.text('Terapkan & periksa ulang'));
      await tester.tap(find.text('Terapkan & periksa ulang'));
      await tester.pumpAndSettle();

      expect(previewBodies.last['manual'], [
        {
          'batch_id': 31,
          'version': 2,
          'quantity': '2',
          'grams_per_unit': '250',
        },
      ]);
      expect(
        find.text('Semua bahan yang dilacak tersedia cukup di stok Pantry!'),
        findsOneWidget,
      );
    },
  );
}
