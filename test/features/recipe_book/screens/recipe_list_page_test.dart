import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/features/dashboard/screens/dashboard_screen.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/widgets/recipe_grid_card.dart';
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
            'missing_ingredients': [
              {'ingredient_code': 'ING-IKAN', 'name': 'Ikan', 'grams': '250'},
              {'ingredient_code': 'ING-ASAM', 'name': 'Asam', 'grams': '10'},
              {'ingredient_code': 'ING-CABAI', 'name': 'Cabai', 'grams': '5'},
            ],
          },
        },
        {
          'recipe_code': 'RCP-02',
          'name': 'Omelet Telur Kosan',
          'meal_type': 'sarapan',
          'guidance': false,
          'cost': null,
        },
        {
          'recipe_code': 'RCP-03',
          'name': 'Tumis Kangkung',
          'meal_type': 'makan_malam',
          'guidance': true,
          'cost': 9000,
          'stock_match': {
            'complete': true,
            'max_servings': 4,
            'soon': false,
            'coverage': 1.0,
            'unknown_expiry': false,
          },
        },
      ],
};

Finder _heroTag(String code) => find.byWidgetPredicate(
  (widget) => widget is Hero && widget.tag == 'recipe-photo-$code',
);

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

  Future<void> openRecipeBook(WidgetTester tester, MockClient client) async {
    await tester.pumpWidget(
      TakarKuyApp(client: client, initialToken: 'token-alena'),
    );
    GoRouter.of(tester.element(find.byType(DashboardScreen)))
        .go(AppRoutes.resep);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'kartu grid bersama: meta waktu · harga, pill stok, dan riwayat bertingkat',
    (tester) async {
      final historyPages = <String?>[];
      final client = MockClient((request) async {
        // Pengguna login mendarat di Dashboard dulu, yang memuat Resep Saya.
        if (request.url.path == '/api/dashboard/recipes/') return _json([]);
        if (request.url.path == '/api/recipes/favorites/') return _json([]);
        if (request.url.path == '/api/recipes/history/') {
          final page = request.url.queryParameters['page'];
          historyPages.add(page);
          return _json({
            'count': 2,
            'page': page == '2' ? 2 : 1,
            'has_next': page != '2',
            'week_count': 2,
            'results': [
              {
                'id': page == '2' ? 11 : 10,
                'recipe_code': 'RCP-01',
                'recipe_name': page == '2'
                    ? 'Sayur Lodeh Lama'
                    : 'Asam Padeh Ikan Tongkol',
                'servings': 2,
                'cooked_at': '2026-11-29T18:30:00+07:00',
                'used_ingredients': [
                  {
                    'name': 'Ikan Tongkol',
                    'unit': 'g',
                    'grams': '500',
                    'quantity_before': '800',
                    'quantity_after': '300',
                  },
                ],
                'external_ingredients': [],
              },
            ],
          });
        }
        return _json(_catalogResponse());
      });

      await openRecipeBook(tester, client);

      expect(find.byType(RecipeGridCard), findsNWidgets(3));
      expect(find.text('Asam Padeh Ikan Tongkol'), findsOneWidget);
      expect(find.text('Makan Siang · Rp 26.500'), findsOneWidget);
      expect(find.text('butuh 3 bahan tambahan'), findsOneWidget);
      expect(find.byIcon(Icons.add_circle), findsOneWidget);
      // Tidak ada hamburger drawer (navigasi memakai FloatingPillNavBar global).
      expect(find.byIcon(Icons.menu), findsNothing);
      // Harga null tidak berubah menjadi Rp 0.
      expect(find.text('Sarapan · Harga belum tersedia'), findsOneWidget);
      expect(find.text('Stok belum dicek'), findsNothing);
      expect(find.text('Lihat resep →'), findsOneWidget);
      expect(find.text('Makan Malam · Rp 9.000'), findsOneWidget);
      expect(find.text('Semua bahan tersedia'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      await tester.tap(find.byTooltip('Riwayat masak'));
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Sudah Masak'), findsOneWidget);
      expect(
        find.textContaining('2 kali masak dalam 7 hari terakhir'),
        findsOneWidget,
      );
      expect(find.textContaining('Pantry: Ikan Tongkol'), findsOneWidget);
      expect(find.text('Sayur Lodeh Lama'), findsNothing);

      await tester.tap(find.text('Muat lebih banyak'));
      await tester.pumpAndSettle();
      expect(historyPages.last, '2');
      expect(find.text('Sayur Lodeh Lama'), findsOneWidget);
      expect(find.text('Muat lebih banyak'), findsNothing);
    },
  );

  testWidgets(
    'filter harga memakai preset kontrak dan menerima nominal sendiri >= Rp 1.000',
    (tester) async {
      final maxPrices = <String?>[];
      final client = MockClient((request) async {
        if (request.url.path == '/api/dashboard/recipes/') return _json([]);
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
        if (request.url.path == '/api/recipes/') {
        maxPrices.add(request.url.queryParameters['max_price']);
      }
        return _json(_catalogResponse());
      });

      await openRecipeBook(tester, client);
      await tester.tap(find.byTooltip('Filter stok & harga'));
      await tester.pumpAndSettle();

      for (final label in [
        'Rp 10.000',
        'Rp 15.000',
        'Rp 25.000',
        'Rp 50.000',
      ]) {
        expect(find.widgetWithText(ActionChip, label), findsOneWidget);
      }
      expect(find.widgetWithText(ActionChip, 'Rp 40.000'), findsNothing);

      await tester.tap(find.widgetWithText(ActionChip, 'Rp 50.000'));
      await tester.ensureVisible(find.text('Terapkan'));
    await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(maxPrices.last, '50000');

      await tester.tap(find.byTooltip('Filter stok & harga'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, '50000'), '500');
      await tester.ensureVisible(find.text('Terapkan'));
    await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Masukkan batas harga minimal Rp 1.000.'),
        findsOneWidget,
      );

      await tester.enterText(find.widgetWithText(TextField, '500'), '12500');
      await tester.ensureVisible(find.text('Terapkan'));
    await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(maxPrices.last, '12500');
    },
  );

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
      return _json({
        'count': 0,
        'page': 1,
        'has_next': false,
        'week_count': 0,
        'results': [],
      });
    });

    await openRecipeBook(tester, client);
    queries.clear();

    await tester.enterText(find.byType(TextField), 'tongkol');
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
    // Foto kartu daftar dan foto hero detail memakai tag Hero yang sama.
    expect(
      find.descendant(
        of: find.byType(RecipeGridCard).first,
        matching: _heroTag('RCP-01'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Asam Padeh Ikan Tongkol'));
    await tester.pumpAndSettle();

    expect(find.byType(RecipeDetailPage), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RecipeDetailPage),
        matching: _heroTag('RCP-01'),
      ),
      findsOneWidget,
    );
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

  testWidgets(
    'layar Tablet menampilkan daftar kiri dan panel detail kanan berdampingan',
    (tester) async {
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
      // Daftar & panel detail di rute yang sama: hanya foto detail yang ber-Hero.
      expect(_heroTag('RCP-01'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(RecipeGridCard),
          matching: find.byType(Hero),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Tablet: Sudah Masak di panel kanan memuat ulang riwayat di daftar',
    (tester) async {
      final view =
          TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
      view.physicalSize = const Size(2400, 1600);
      view.devicePixelRatio = 2;
      var historyCalls = 0;

      final client = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/dashboard/recipes/') return _json([]);
        if (path == '/api/recipes/RCP-01/') {
          return _json(_detailResponse('RCP-01'));
        }
        if (path == '/api/recipes/favorites/') return _json([]);
        if (path == '/api/recipes/cook/preview/') {
          return _json({'name': 'Asam Padeh Ikan Tongkol', 'complete': true});
        }
        if (path == '/api/recipes/cook/') {
          return _json({
            'history_id': 5,
            'name': 'Asam Padeh Ikan Tongkol',
            'consumed': [],
          }, 201);
        }
        if (path == '/api/recipes/history/') {
          historyCalls++;
          return _json({
            'count': historyCalls - 1,
            'page': 1,
            'has_next': false,
            'week_count': historyCalls - 1,
            'results': [],
          });
        }
        return _json(_catalogResponse());
      });

      await openRecipeBook(tester, client);
      await tester.tap(find.text('Asam Padeh Ikan Tongkol'));
      await tester.pumpAndSettle();
      final before = historyCalls;

      await tester.tap(find.text('Sudah Masak'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Periksa Pemakaian Stok'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut Konfirmasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Konfirmasi Masak'));
      await tester.pumpAndSettle();

      expect(historyCalls, before + 1);
    },
  );

  testWidgets('ganti chip filter memudar ke daftar baru lalu menetap', (
    tester,
  ) async {
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/dashboard/recipes/') return _json([]);
      if (path == '/api/recipes/favorites/') return _json([]);
      if (path == '/api/recipes/history/') {
        return _json({
          'count': 0,
          'page': 1,
          'has_next': false,
          'week_count': 0,
          'results': [],
        });
      }
      final all = _catalogResponse()['results'] as List<Map<String, dynamic>>;
      final meal = request.url.queryParameters['meal'];
      return _json(
        _catalogResponse(
          items: [
            for (final item in all)
              if (meal == null || item['meal_type'] == meal) item,
          ],
        ),
      );
    });

    await openRecipeBook(tester, client);
    expect(find.text('Asam Padeh Ikan Tongkol'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Sarapan'));
    await tester.pump(const Duration(milliseconds: 60));
    // Daftar lama masih memudar keluar selama transisi.
    expect(find.text('Asam Padeh Ikan Tongkol'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Asam Padeh Ikan Tongkol'), findsNothing);
    expect(find.text('Omelet Telur Kosan'), findsOneWidget);
    expect(find.byType(RecipeGridCard), findsOneWidget);
  });
}
