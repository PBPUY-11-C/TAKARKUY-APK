import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/core/widgets/recipe_grid_card.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';
import 'package:takarkuy_apk/features/dashboard/data/dashboard_models.dart';
import 'package:takarkuy_apk/features/dashboard/providers/dashboard_provider.dart';
import 'package:takarkuy_apk/features/dashboard/screens/dashboard_screen.dart';
import 'package:takarkuy_apk/main.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

Map<String, dynamic> _sampleSummary({
  List<Map<String, dynamic>>? plans,
  Map<String, dynamic>? unsavedDraft,
}) => {
  'today': '2026-12-06',
  'plans':
      plans ??
      [
        {
          'id': 'plan-uuid-1',
          'title': 'Rencana Hemat Minggu Ini',
          'remaining': 50000,
          'over_budget': false,
          'today_meals': [
            {
              'slot_id': 1,
              'label': 'Sarapan',
              'name': 'Nasi Goreng Telur',
              'servings': 2,
              'status': 'planned',
            },
          ],
        },
      ],
  'week': const [],
  'week_has_meals': false,
  'unsaved_draft': unsavedDraft,
  'stock_counts': {'total': 6, 'soon': 2, 'unknown': 1, 'expired': 1},
  'stock_groups': {
    'soon': [
      {
        'id': 10,
        'name': 'Bayam Segar',
        'quantity': '150.000000', // Decimal string dari DRF
        'unit': 'g',
        'expiry_source': 'estimate',
        'estimated_expires_on': '2026-12-08',
        'days_left': 2,
      },
    ],
    'unknown': const [],
    'expired': [
      {
        'id': 11,
        'name': 'Susu UHT',
        'quantity': '1.500000',
        'unit': 'liter',
        'expiry_source': 'label',
        'estimated_expires_on': '2026-12-04',
        'days_left': -2,
      },
    ],
  },
  'cooking_count': 4,
  'recent_cooking': [
    {
      'id': 5,
      'recipe': 'RCP-SUP',
      'recipe_name': 'Sup Bayam Bening',
      'servings': 2,
      'cooked_at': '2026-12-05T10:30:00Z',
    },
  ],
  'my_recipe_count': 3,
};

/// Halaman `/api/recipes/`; `stock_match` hanya terisi saat `?stock=best`, seperti di server.
Map<String, dynamic> _sampleRecipes(http.Request request) => {
  'count': 2,
  'page': 1,
  'has_next': false,
  'servings': 2,
  'results': [
    if (request.url.queryParameters['stock'] == 'best') ...[
      {
        'recipe_code': 'RCP-SUP',
        'name': 'Sup Bayam',
        'meal_type': 'makan_siang',
        'guidance': true,
        'cost': 9000,
        'stock_match': {
          'complete': true,
          'max_servings': 3,
          'soon': true,
          'coverage': 1.0,
          'available': [
            {
              'ingredient_code': 'ING-BAYAM',
              'name': 'Bayam',
              'grams': '150',
              'required_grams': '150',
            },
          ],
          'missing_ingredients': const [],
          'missing': const [],
          'unknown_expiry': false,
        },
      },
      {
        'recipe_code': 'RCP-TUMIS',
        'name': 'Tumis Kangkung',
        'meal_type': 'makan_malam',
        'guidance': true,
        'cost': 11000,
        'stock_match': {
          'complete': false,
          'max_servings': 2,
          'soon': false,
          'coverage': 0.75,
          'available': const [],
          'missing_ingredients': [
            {'ingredient_code': 'ING-A', 'name': 'A', 'grams': '10'},
            {'ingredient_code': 'ING-B', 'name': 'B', 'grams': '5'},
          ],
          'missing': const [],
          'unknown_expiry': false,
        },
      },
    ] else
      {
        'recipe_code': 'RCP-SUP',
        'name': 'Sup Bayam',
        'meal_type': 'makan_siang',
        'guidance': true,
        'cost': 9000,
        'stock_match': null,
      },
  ],
};

void main() {
  group('DashboardProvider', () {
    test('memuat summary (Decimal string) dan saran resep pantry', () async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/dashboard/summary/') {
          return _json(_sampleSummary());
        }
        if (request.url.path == '/api/recipes/') {
          return _json(_sampleRecipes(request));
        }
        return _json({}, 404);
      });
      final provider = DashboardProvider(
        DashboardRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
      );

      await provider.load();

      expect(provider.loading, isFalse);
      expect(provider.error, isNull);
      expect(provider.summary!.plans.single.title, 'Rencana Hemat Minggu Ini');
      expect(provider.summary!.stockGroups.soon.single.quantity, 150.0);
      expect(provider.summary!.stockGroups.soon.single.quantityText, '150 g');
      expect(provider.summary!.stockGroups.expired.single.quantityText, '1.5 liter');
      // Resep cocok stok di depan dan tidak muncul lagi dari katalog.
      expect(
        [for (final recipe in provider.recommendedRecipes) recipe.recipeCode],
        ['RCP-SUP', 'RCP-TUMIS'],
      );
      expect(
        provider.recommendedRecipes.first.stockMatch?.complete,
        isTrue,
      );
    });

    test('tetap berhasil memuat dashboard meski saran resep gagal', () async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/dashboard/summary/') {
          return _json(_sampleSummary());
        }
        return _json({'error': 'Gagal'}, 500);
      });
      final provider = DashboardProvider(
        DashboardRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
      );

      await provider.load();

      expect(provider.error, isNull);
      expect(provider.summary, isNotNull);
      expect(provider.recommendedRecipes, isEmpty);
      expect(provider.recommendationsError, 'Gagal');
    });

    test('ringkasan tampil tanpa menunggu saran resep', () async {
      final gate = Completer<http.Response>();
      final client = MockClient(
        (request) => request.url.path == '/api/dashboard/summary/'
            ? Future.value(_json(_sampleSummary()))
            : gate.future,
      );
      final provider = DashboardProvider(
        DashboardRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
      );

      final loading = provider.load();
      await pumpEventQueue();
      expect(provider.loading, isFalse);
      expect(provider.summary, isNotNull);
      expect(provider.recommendationsLoading, isTrue);

      gate.complete(_json({'error': 'Gagal'}, 500));
      await loading;
      expect(provider.recommendationsLoading, isFalse);
    });
  });

  group('DashboardScreen', () {
    testWidgets('saran resep gagal: pesan dan Coba Lagi yang memuat ulang', (tester) async {
      tester.view.physicalSize = const Size(1170, 6000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      var fail = true;
      final client = MockClient((request) async {
        if (request.url.path == '/api/dashboard/summary/') return _json(_sampleSummary());
        if (fail) return _json({'error': 'Resep gagal dimuat.'}, 500);
        return request.url.path == '/api/recipes/' ? _json(_sampleRecipes(request)) : _json([]);
      });
      final api = ApiClient(client: client, baseUrl: 'https://api.test')..token = 'abc';
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AuthState(api, username: 'budi', token: 'abc'),
          child: MaterialApp(home: DashboardScreen(repository: DashboardRepository(api))),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Resep gagal dimuat.'), findsOneWidget);

      fail = false;
      await tester.ensureVisible(find.text('Coba Lagi'));
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Resep gagal dimuat.'), findsNothing);
      expect(find.text('Sup Bayam'), findsWidgets);
    });

    testWidgets('menampilkan data nyata dari API tanpa BottomNavigationBar lokal', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final client = MockClient((request) async {
        if (request.url.path == '/api/dashboard/summary/') {
          return _json(_sampleSummary());
        }
        if (request.url.path == '/api/recipes/') {
          return _json(_sampleRecipes(request));
        }
        return _json({}, 404);
      });
      final api = ApiClient(client: client, baseUrl: 'https://api.test');
      final auth = AuthState(api, token: 'tok', username: 'alfredo');

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ApiClient>.value(value: api),
            ChangeNotifierProvider<AuthState>.value(value: auth),
          ],
          child: MaterialApp(
            home: DashboardScreen(repository: DashboardRepository(api)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(find.text('DASHBOARD'), findsNothing);
      expect(find.text('Rencana Aktif'), findsNothing);
      expect(find.text('Total Masak'), findsNothing);
      expect(find.text('Hai, alfredo 👋'), findsOneWidget);
      expect(find.text('Rencana Hemat Minggu Ini'), findsOneWidget);
      expect(find.textContaining('Rp 50.000'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Bayam Segar'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bayam Segar'), findsOneWidget);
      expect(find.text('Susu UHT'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Rekomendasi Resep'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Rekomendasi Resep'), findsOneWidget);
      expect(find.byType(RecipeGridCard), findsNWidgets(2));
      expect(find.text('Semua bahan tersedia'), findsOneWidget);
      expect(find.text('Kurang 2 bahan'), findsOneWidget);
      expect(find.text('Terakhir Dimasak'), findsNothing);
    });

    testWidgets(
      'Rekomendasi Masakan menampilkan katalog resep meski pantry kosong',
      (tester) async {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);

        final client = MockClient((request) async {
          if (request.url.path == '/api/dashboard/summary/') {
            return _json(_sampleSummary());
          }
          if (request.url.queryParameters['stock'] == 'best') {
            return _json({'count': 0, 'servings': 2, 'results': const []});
          }
          if (request.url.path == '/api/recipes/') {
            return _json({
              'count': 2,
              'page': 1,
              'has_next': false,
              'servings': 2,
              'results': [
                {
                  'recipe_code': 'RCP-NASI',
                  'name': 'Nasi Goreng Telur',
                  'meal_type': 'sarapan',
                  'guidance': false,
                  'cost': 12000,
                },
                {
                  'recipe_code': 'RCP-SOTO',
                  'name': 'Soto Ayam Bening',
                  'meal_type': 'makan_siang',
                  'guidance': false,
                  'cost': 16000,
                },
              ],
            });
          }
          return _json({}, 404);
        });
        final api = ApiClient(client: client, baseUrl: 'https://api.test');

        await tester.pumpWidget(
          MaterialApp(
            home: DashboardScreen(repository: DashboardRepository(api)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Rekomendasi Resep'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Rekomendasi Resep'), findsOneWidget);
        expect(find.text('Nasi Goreng Telur'), findsOneWidget);
        expect(find.text('Soto Ayam Bening'), findsOneWidget);
        expect(find.byType(RecipeGridCard), findsNWidgets(2));
        expect(find.text('Terakhir Dimasak'), findsNothing);
      },
    );

    testWidgets('menampilkan banner Lanjutkan Draft saat belum ada rencana aktif', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final client = MockClient((request) async {
        if (request.url.path == '/api/dashboard/summary/') {
          return _json(
            _sampleSummary(
              plans: const [],
              unsavedDraft: {'id': 'draft-1', 'title': 'Draft Menu 3 Hari'},
            ),
          );
        }
        return _json({'recipes': const [], 'servings': 2});
      });
      final api = ApiClient(client: client, baseUrl: 'https://api.test');

      await tester.pumpWidget(
        MaterialApp(home: DashboardScreen(repository: DashboardRepository(api))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lanjutkan Draft'), findsOneWidget);
      expect(find.text('Draft Menu 3 Hari'), findsOneWidget);
    });

    testWidgets('dashboard guest dialihkan ke login dan dapat membuka daftar', (
      tester,
    ) async {
      await tester.pumpWidget(const TakarKuyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mulai Sekarang'));
      await tester.pumpAndSettle();
      expect(find.text('Masak hemat mulai dari dapurmu'), findsOneWidget);

      await tester.ensureVisible(find.text('Daftar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();
      expect(find.text('Buat Akun Baru'), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Masak hemat mulai dari dapurmu'), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Mulai Sekarang'), findsOneWidget);
    });

    testWidgets('tombol Sudah dimasak di hero dashboard memanggil endpoint cook', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      var cooked = false;
      final calls = <(String, String)>[];
      final client = MockClient((request) async {
        calls.add((request.method, request.url.path));
        if (request.url.path == '/api/planner/meals/1/cook/') {
          cooked = request.method == 'POST';
          return _json({
            'slot_id': 1,
            'plan_id': 'plan-uuid-1',
            'status': cooked ? 'cooked' : 'planned',
            'used': [],
            'short': [],
          });
        }
        if (request.url.path == '/api/dashboard/summary/') {
          return _json(
            _sampleSummary(
              plans: [
                {
                  'id': 'plan-uuid-1',
                  'title': 'Rencana Hemat Minggu Ini',
                  'remaining': 50000,
                  'over_budget': false,
                  'today_meals': [
                    {
                      'slot_id': 1,
                      'recipe_code': 'RCP-NASI',
                      'label': 'Sarapan',
                      'name': 'Nasi Goreng Telur',
                      'servings': 2,
                      'status': cooked ? 'cooked' : 'planned',
                      'can_cook': !cooked,
                      'can_undo': cooked,
                    },
                  ],
                },
              ],
            ),
          );
        }
        return _json(_sampleRecipes(request));
      });
      final api = ApiClient(client: client, baseUrl: 'https://api.test');

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(repository: DashboardRepository(api)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sudah dimasak'));
      await tester.pumpAndSettle();

      expect(calls, contains(('POST', '/api/planner/meals/1/cook/')));
      expect(find.text('Batal masak'), findsOneWidget);
    });
  });

  group('DashboardScreen motion (Wave 3)', () {
    Future<void> pumpDashboard(
      WidgetTester tester, {
      bool reduced = false,
    }) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final client = MockClient((request) async {
        if (request.url.path == '/api/dashboard/summary/') {
          return _json(_sampleSummary());
        }
        if (request.url.path == '/api/recipes/') {
          return _json(_sampleRecipes(request));
        }
        return _json({}, 404);
      });
      final api = ApiClient(client: client, baseUrl: 'https://api.test');
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData.fromView(tester.view)
              .copyWith(disableAnimations: reduced),
          child: MaterialApp(
            home: DashboardScreen(repository: DashboardRepository(api)),
          ),
        ),
      );
      await tester.pump(); // data API selesai, konten mulai masuk
    }

    Finder staggerOf(Finder child) =>
        find.ancestor(of: child, matching: find.byType(StaggeredFadeSlide));

    Finder fadeInside(Finder child) => find.descendant(
      of: staggerOf(child).first,
      matching: find.byType(Opacity),
    );

    testWidgets(
      'banner, aksi cepat, Segera Digunakan, dan kartu resep masuk bertahap',
      (tester) async {
        await pumpDashboard(tester);
        await tester.pump(const Duration(milliseconds: 60));

        expect(
          staggerOf(find.text('Rencana Hemat Minggu Ini')),
          findsOneWidget,
        );
        expect(staggerOf(find.text('Pindai Struk')), findsOneWidget);
        final opacity = tester.widget<Opacity>(
          fadeInside(find.text('Rencana Hemat Minggu Ini')).first,
        );
        expect(opacity.opacity, inExclusiveRange(0, 1));

        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Bayam Segar'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(staggerOf(find.text('Bayam Segar')), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Sup Bayam'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(staggerOf(find.byType(RecipeGridCard)), findsNWidgets(2));
      },
    );

    testWidgets('lingkaran aksi cepat memakai TakarTapScale', (tester) async {
      await pumpDashboard(tester);
      await tester.pumpAndSettle();
      for (final icon in [
        Icons.calendar_month_outlined,
        Icons.document_scanner_outlined,
        Icons.menu_book_outlined,
        Icons.storefront_outlined,
      ]) {
        expect(
          find.ancestor(
            of: find.byIcon(icon).last, // menu_book juga ada di header
            matching: find.byType(TakarTapScale),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets(
      'foto kartu "Rekomendasi Masakan" dibungkus Hero recipe-photo-<kode>',
      (tester) async {
        await pumpDashboard(tester);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Sup Bayam'),
          300,
          scrollable: find.byType(Scrollable).first,
        );

        for (final code in ['RCP-SUP', 'RCP-TUMIS']) {
          final hero = find.byWidgetPredicate(
            (w) => w is Hero && w.tag == 'recipe-photo-$code',
          );
          expect(hero, findsOneWidget);
          expect(
            find.ancestor(of: hero, matching: find.byType(RecipeGridCard)),
            findsOneWidget,
          );
        }
      },
    );

    testWidgets('gerakan dikurangi: konten langsung tampil tanpa fade', (
      tester,
    ) async {
      await pumpDashboard(tester, reduced: true);
      expect(find.text('Rencana Hemat Minggu Ini'), findsOneWidget);
      expect(staggerOf(find.text('Rencana Hemat Minggu Ini')), findsOneWidget);
      expect(fadeInside(find.text('Rencana Hemat Minggu Ini')), findsNothing);
      await tester.pumpAndSettle();
    });
  });
}
