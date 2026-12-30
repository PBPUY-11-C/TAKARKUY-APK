import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/features/recipe_book/screens/recipe_detail_page.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _detailPayload({
  int servings = 2,
  Map<String, dynamic>? note,
}) => {
  'recipe_code': 'RCP-01',
  'name': 'Asam Padeh Ikan Tongkol',
  'meal_type': 'makan_siang',
  'servings': servings,
  'cost': 13000 * servings,
  'ingredients': [
    {
      'ingredient_code': 'ING-IKAN',
      'name': 'Ikan Tongkol Segar',
      'grams': '${250 * servings}.0',
      'tracked': true,
      'missing': '${50 * servings}.0',
    },
    {
      'ingredient_code': 'ING-GARAM',
      'name': 'Garam Dapur',
      'grams': '${2 * servings}.0',
      'tracked': false,
      'common_staple': true,
      'missing': '0',
    },
  ],
  'nutrition': {
    'calories': '${300 * servings}.0',
    'protein': '${35 * servings}.0',
    'carbs': '${25 * servings}.0',
    'fat': '${6 * servings}.0',
  },
  'complete': false,
  'unknown_expiry': false,
  'guidance': true,
  'steps': [
    'Lumuri ikan dengan sedikit garam.',
    'Didihkan bumbu asam padeh lalu masukkan ikan.',
  ],
  'favorite': false,
  'note': note,
};

Widget _wrapWithApi(MockClient client, Widget child) {
  final api = ApiClient(client: client, baseUrl: 'https://api.test')
    ..token = 'token-alena';
  return Provider<ApiClient>.value(
    value: api,
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}

// Daftar vertikal utama (selain daftar pill porsi yang menyamping).
Finder get _mainScroll => find.byType(Scrollable).first;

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

  testWidgets(
    'input porsi memperbarui takaran, Estimasi Biaya di bar bawah, dan menampilkan gizi per 1 porsi',
    (tester) async {
      final requestedServings = <String?>[];
      final client = MockClient((request) async {
        requestedServings.add(request.url.queryParameters['servings']);
        final s =
            int.tryParse(request.url.queryParameters['servings'] ?? '') ?? 2;
        return _json(_detailPayload(servings: s));
      });

      await tester.pumpWidget(
        _wrapWithApi(client, const RecipeDetailPage(recipeCode: 'RCP-01')),
      );
      await tester.pumpAndSettle();

      // Bar bawah lengket: menampilkan Estimasi Biaya (tanpa Mode Masak maupun Sudah Masak).
      expect(find.text('Estimasi Biaya'), findsOneWidget);
      expect(find.text('Rp 26.000'), findsOneWidget);
      expect(find.text('Mode Masak'), findsNothing);
      expect(find.text('Sudah Masak'), findsNothing);
      expect(find.textContaining('Foto:'), findsNothing);

      final servingsField = find.byKey(const ValueKey('recipe-servings-input'));
      expect(servingsField, findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('500 g'),
        200,
        scrollable: _mainScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('Kurang 100 g di Pantry'), findsOneWidget);

      await tester.ensureVisible(find.byTooltip('Tambah porsi'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tambah porsi'));
      await tester.pumpAndSettle();

      expect(requestedServings.last, '3');
      expect(find.text('Rp 39.000'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('750 g'),
        200,
        scrollable: _mainScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('750 g'), findsOneWidget);

      // Gizi berada di bawah tab Bahan/Langkah dan menampilkan per 1 porsi tanpa toggle Total.
      await tester.scrollUntilVisible(
        find.text('Per 1 porsi'),
        200,
        scrollable: _mainScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('Per 1 porsi'), findsOneWidget);
      expect(find.textContaining('Total ('), findsNothing);
      // Pill di atas dan tabel gizi memakai angka per porsi yang sama.
      expect(find.textContaining('300 kkal'), findsNWidgets(2));
    },
  );

  testWidgets('hanya 2 tab Bahan | Langkah tanpa tab Catatan', (tester) async {
    final client = MockClient(
      (_) async => _json(_detailPayload(note: {'content': 'Catatan lama.'})),
    );
    await tester.pumpWidget(
      _wrapWithApi(client, const RecipeDetailPage(recipeCode: 'RCP-01')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bahan'), findsOneWidget);
    expect(find.text('Langkah'), findsOneWidget);
    expect(find.text('Catatan'), findsNothing);
    expect(find.text('Catatan lama.'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Ikan Tongkol Segar'),
      200,
      scrollable: _mainScroll,
    );
    expect(find.text('Lumuri ikan dengan sedikit garam.'), findsNothing);

    await tester.ensureVisible(find.text('Langkah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Langkah'));
    await tester.pump(const Duration(milliseconds: 100));
    // Di tengah transisi isi lama memudar keluar dan isi baru masuk.
    expect(find.text('Ikan Tongkol Segar'), findsOneWidget);
    expect(find.text('Lumuri ikan dengan sedikit garam.'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Lumuri ikan dengan sedikit garam.'),
      200,
      scrollable: _mainScroll,
    );
    expect(find.text('Ikan Tongkol Segar'), findsNothing);
  });

  testWidgets('peringatan halus tampil hanya bila unknown_expiry true', (
    tester,
  ) async {
    var unknown = true;
    final client = MockClient(
      (_) async => _json({..._detailPayload(), 'unknown_expiry': unknown}),
    );
    await tester.pumpWidget(
      _wrapWithApi(client, const RecipeDetailPage(recipeCode: 'RCP-01')),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('belum punya tanggal kedaluwarsa'),
      findsOneWidget,
    );

    unknown = false;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _wrapWithApi(client, const RecipeDetailPage(recipeCode: 'RCP-01')),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('belum punya tanggal kedaluwarsa'),
      findsNothing,
    );
  });

  testWidgets('tombol bulat Kembali & Favorit di atas foto hero', (
    tester,
  ) async {
    final favoriteCalls = <(String, String)>[];
    final client = MockClient((request) async {
      if (request.method == 'PUT' || request.method == 'DELETE') {
        favoriteCalls.add((request.method, request.url.path));
        return _json({'favorite': request.method == 'PUT'});
      }
      return _json(_detailPayload());
    });
    final api = ApiClient(client: client, baseUrl: 'https://api.test')
      ..token = 'token-alena';
    await tester.pumpWidget(
      Provider<ApiClient>.value(
        value: api,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const RecipeDetailPage(recipeCode: 'RCP-01'),
                ),
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Kembali'), findsOneWidget);
    expect(find.bySemanticsLabel('Simpan ke favorit'), findsOneWidget);
    expect(
      tester.getSize(find.byTooltip('Kembali')).height,
      greaterThanOrEqualTo(48),
    );

    await tester.tap(find.byTooltip('Simpan ke favorit'));
    await tester.pumpAndSettle();
    expect(favoriteCalls.single, ('PUT', '/api/recipes/favorites/RCP-01/'));
    expect(find.byTooltip('Hapus dari favorit'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(RecipeDetailPage), findsNothing);
    semantics.dispose();
  });

  testWidgets('Favorit ♥ micro-pop + getar ringan, foto ber-Hero sama tag daftar', (
    tester,
  ) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final client = MockClient((request) async {
      if (request.method == 'PUT') return _json({'favorite': true});
      return _json(_detailPayload());
    });
    await tester.pumpWidget(
      _wrapWithApi(client, const RecipeDetailPage(recipeCode: 'RCP-01')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Hero && widget.tag == 'recipe-photo-RCP-01',
      ),
      findsOneWidget,
    );

    double scale() => tester
        .widget<AnimatedScale>(
          find
              .ancestor(
                of: find.byType(IconButton).last,
                matching: find.byType(AnimatedScale),
              )
              .first,
        )
        .scale;
    expect(scale(), 1);

    await tester.tap(find.byTooltip('Simpan ke favorit'));
    await tester.pump();
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    expect(scale(), greaterThan(1));
    await tester.pumpAndSettle();
    expect(scale(), 1);
    expect(find.byTooltip('Hapus dari favorit'), findsOneWidget);
  });

  testWidgets('menampilkan kredit dan lisensi foto ketika metadata tersedia', (
    tester,
  ) async {
    final client = MockClient(
      (_) async => _json({
        ..._detailPayload(),
        'photo': {
          'image_url': 'https://api.test/static/foto.jpg',
          'creator': 'Sari Wulandari',
          'license_name': 'CC BY 4.0',
          'license_url': 'https://creativecommons.org/licenses/by/4.0/',
        },
      }),
    );

    await tester.pumpWidget(
      _wrapWithApi(client, const RecipeDetailPage(recipeCode: 'RCP-01')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Foto: Sari Wulandari, CC BY 4.0'), findsOneWidget);
  });

  testWidgets(
    'saat dibuka dari jadwal rencana, tombol Sudah dimasak memanggil POST & DELETE cook',
    (tester) async {
      final calls = <(String, String)>[];
      final client = MockClient((request) async {
        calls.add((request.method, request.url.path));
        if (request.url.path == '/api/planner/meals/77/cook/') {
          if (request.method == 'POST') {
            return _json({
              'slot_id': 77,
              'plan_id': 'plan-1',
              'status': 'cooked',
              'recipe_code': 'RCP-01',
              'name': 'Asam Padeh Ikan Tongkol',
              'servings': 2,
              'cooked_at': '2026-12-30T10:00:00Z',
              'used': [],
              'short': [],
            });
          }
          return _json({'slot_id': 77, 'plan_id': 'plan-1', 'status': 'planned'});
        }
        return _json(_detailPayload());
      });

      await tester.pumpWidget(
        _wrapWithApi(
          client,
          const RecipeDetailPage(
            recipeCode: 'RCP-01',
            mealSlotId: 77,
            canCook: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sudah dimasak'));
      await tester.pumpAndSettle();
      expect(calls, contains(('POST', '/api/planner/meals/77/cook/')));
      expect(find.text('Sudah dimasak · Urungkan'), findsOneWidget);

      await tester.tap(find.text('Sudah dimasak · Urungkan'));
      await tester.pumpAndSettle();
      expect(calls, contains(('DELETE', '/api/planner/meals/77/cook/')));
      expect(find.text('Sudah dimasak'), findsOneWidget);
    },
  );
}
