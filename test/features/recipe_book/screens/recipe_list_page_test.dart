import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/features/dashboard/screens/dashboard_screen.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/features/recipe_book/screens/recipe_detail_page.dart';
import 'package:takarkuy_apk/features/recipe_book/screens/recipe_list_page.dart';
import 'package:takarkuy_apk/main.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _catalogResponse({List<Map<String, dynamic>>? items}) => {
  'count': items?.length ?? 2,
  'page': 1,
  'has_next': false,
  'servings': 2,
  'results':
      items ??
      [
        {
          'recipe_code': 'RCP-01',
          'name': 'Asam Padeh Ikan Tongkol',
          'meal_type': 'makan_siang',
          'guidance': true,
          'cost': 26500,
          'stock_match': {
            'complete': false,
            'max_servings': 1,
            'soon': true,
            'coverage': 0.75,
            'unknown_expiry': false,
          },
        },
        {
          'recipe_code': 'RCP-02',
          'name': 'Omelet Telur Kosan',
          'meal_type': 'sarapan',
          'guidance': false,
          'cost': null,
        },
      ],
};

Map<String, dynamic> _detailResponse(String code) => {
  'recipe_code': code,
  'name': code == 'RCP-02' ? 'Omelet Telur Kosan' : 'Asam Padeh Ikan Tongkol',
  'meal_type': 'makan_siang',
  'servings': 2,
  'cost': 26500,
  'ingredients': [
    {
      'ingredient_code': 'ING-IKAN',
      'name': 'Ikan Tongkol Segar',
      'grams': '500.0',
      'tracked': true,
      'missing': '0',
    },
  ],
  'nutrition': {'calories': '595.2'},
  'complete': true,
  'unknown_expiry': false,
  'guidance': true,
  'steps': ['Bersihkan ikan dan lumuri garam.', 'Masak kuah asam padeh.'],
  'favorite': false,
  'note': null,
};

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

  Future<void> openRecipeBook(
    WidgetTester tester,
    MockClient client,
  ) async {
    await tester.pumpWidget(
      TakarKuyApp(client: client, initialToken: 'token-alena'),
    );
    GoRouter.of(tester.element(find.byType(DashboardScreen))).go(AppRoutes.resep);
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan kartu resep, harga null aman, dan lembar riwayat masak', (
    tester,
  ) async {
    final client = MockClient((request) async {
      // Pengguna login mendarat di Dashboard dulu, yang memuat Resep Saya.
      if (request.url.path == '/api/dashboard/recipes/') return _json([]);
      if (request.url.path == '/api/recipes/favorites/') return _json([]);
      if (request.url.path == '/api/recipes/history/') {
        return _json({
          'count': 1,
          'page': 1,
          'has_next': false,
          'week_count': 2,
          'results': [
            {
              'id': 10,
              'recipe_code': 'RCP-01',
              'recipe_name': 'Asam Padeh Ikan Tongkol',
              'servings': 2,
              'cooked_at': '2026-11-29T18:30:00+07:00',
              'used_ingredients': [
                {'ingredient_code': 'ING-IKAN', 'grams': '500'},
              ],
              'external_ingredients': [],
            },
          ],
        });
      }
      return _json(_catalogResponse());
    });

    await openRecipeBook(tester, client);

    expect(find.text('Asam Padeh Ikan Tongkol'), findsOneWidget);
    expect(find.text('Rp26.500 estimasi belanja'), findsOneWidget);
    expect(find.text('Omelet Telur Kosan'), findsOneWidget);
    expect(find.text('Estimasi harga belum tersedia'), findsOneWidget);
    expect(find.textContaining('75% stok cocok'), findsOneWidget);

    await tester.tap(find.text('Riwayat (2)'));
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Sudah Masak'), findsOneWidget);
    expect(
      find.textContaining('2 kali masak dalam 7 hari terakhir'),
      findsOneWidget,
    );
  });

  testWidgets('pencarian memakai debounce 350ms sebelum memanggil API', (
    tester,
  ) async {
    final queries = <String?>[];
    final client = MockClient((request) async {
      // Pengguna login mendarat di Dashboard dulu, yang memuat Resep Saya.
      if (request.url.path == '/api/dashboard/recipes/') return _json([]);
      if (request.url.path == '/api/recipes/') {
        queries.add(request.url.queryParameters['q']);
        return _json(_catalogResponse());
      }
      if (request.url.path == '/api/recipes/favorites/') return _json([]);
      return _json({'count': 0, 'page': 1, 'has_next': false, 'week_count': 0, 'results': []});
    });

    await openRecipeBook(tester, client);
    queries.clear();

    await tester.enterText(
      find.byType(TextField),
      'tongkol',
    );
    await tester.pump(const Duration(milliseconds: 200));
    // Belum 350 ms -> request pencarian belum dikirim.
    expect(queries, isEmpty);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(queries, ['tongkol']);
  });

  testWidgets('ketuk kartu di HP membuka rute /resep/:code', (tester) async {
    final client = MockClient((request) async {
      // Pengguna login mendarat di Dashboard dulu, yang memuat Resep Saya.
      if (request.url.path == '/api/dashboard/recipes/') return _json([]);
      if (request.url.path == '/api/recipes/RCP-01/') {
        return _json(_detailResponse('RCP-01'));
      }
      if (request.url.path == '/api/recipes/favorites/') return _json([]);
      if (request.url.path == '/api/recipes/history/') {
        return _json({
          'count': 0,
          'page': 1,
          'has_next': false,
          'week_count': 0,
          'results': [],
        });
      }
      return _json(_catalogResponse());
    });

    await openRecipeBook(tester, client);
    await tester.tap(find.text('Asam Padeh Ikan Tongkol'));
    await tester.pumpAndSettle();

    expect(find.byType(RecipeDetailPage), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ikan Tongkol Segar'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(RecipeDetailPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Ikan Tongkol Segar'), findsOneWidget);
  });

  testWidgets('layar Tablet menampilkan daftar kiri dan panel detail kanan berdampingan', (
    tester,
  ) async {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(2400, 1600);
    view.devicePixelRatio = 2;

    final client = MockClient((request) async {
      // Pengguna login mendarat di Dashboard dulu, yang memuat Resep Saya.
      if (request.url.path == '/api/dashboard/recipes/') return _json([]);
      if (request.url.path == '/api/recipes/RCP-01/') {
        return _json(_detailResponse('RCP-01'));
      }
      if (request.url.path == '/api/recipes/favorites/') return _json([]);
      if (request.url.path == '/api/recipes/history/') {
        return _json({
          'count': 0,
          'page': 1,
          'has_next': false,
          'week_count': 0,
          'results': [],
        });
      }
      return _json(_catalogResponse());
    });

    await openRecipeBook(tester, client);
    expect(find.text('Pilih Resep di Panel Kiri'), findsOneWidget);

    await tester.tap(find.text('Asam Padeh Ikan Tongkol'));
    await tester.pumpAndSettle();

    expect(find.byType(RecipeListPage), findsOneWidget);
    expect(find.byType(RecipeDetailPage), findsOneWidget);
    expect(find.text('Ikan Tongkol Segar'), findsOneWidget);
  });
}
