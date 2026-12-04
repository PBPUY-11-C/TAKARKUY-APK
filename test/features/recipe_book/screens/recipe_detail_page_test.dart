import 'dart:convert';

import 'package:flutter/material.dart';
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

  testWidgets('mengubah porsi memperbarui takaran bahan, harga, dan toggle gizi', (
    tester,
  ) async {
    final requestedServings = <String?>[];
    final client = MockClient((request) async {
      requestedServings.add(request.url.queryParameters['servings']);
      final s = int.tryParse(request.url.queryParameters['servings'] ?? '') ?? 2;
      return _json(_detailPayload(servings: s));
    });

    await tester.pumpWidget(
      _wrapWithApi(client, const RecipeDetailPage(recipeCode: 'RCP-01')),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 porsi'), findsOneWidget);
    expect(find.textContaining('Rp26.000 total'), findsOneWidget);
    // Banner visual resep mendorong daftar bahan ke bawah layar HP.
    await tester.scrollUntilVisible(find.text('500 g'), 200);
    await tester.pumpAndSettle();
    expect(find.text('500 g'), findsOneWidget);
    expect(find.text('Kurang 100 g di Pantry'), findsOneWidget);

    // Tambah porsi menjadi 3 -> memanggil endpoint dengan servings=3.
    await tester.scrollUntilVisible(find.byTooltip('Tambah porsi'), -200);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah porsi'));
    await tester.pumpAndSettle();

    expect(requestedServings.last, '3');
    expect(find.text('3 porsi'), findsOneWidget);
    expect(find.textContaining('Rp39.000 total'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('750 g'), 200);
    await tester.pumpAndSettle();
    expect(find.text('750 g'), findsOneWidget);

    // Toggle gizi dari Per porsi (300.0 kkal) ke Total (900.0 kkal).
    await tester.scrollUntilVisible(find.text('Total (3)'), 250);
    await tester.pumpAndSettle();
    expect(find.textContaining('300.0 kkal'), findsOneWidget);

    await tester.tap(find.text('Total (3)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('900.0 kkal'), findsOneWidget);
  });

  testWidgets('menyimpan catatan pribadi lalu geser untuk hapus dan tekan Batal (Undo)', (
    tester,
  ) async {
    final notePosts = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      if (request.method == 'POST' && request.url.path == '/api/recipes/notes/') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        notePosts.add(body);
        final content = body['content'] as String;
        return _json({
          'saved': content.isNotEmpty,
          'updated_at': '2026-11-29T12:00:00Z',
        });
      }
      return _json(_detailPayload());
    });

    await tester.pumpWidget(
      _wrapWithApi(client, const RecipeDetailPage(recipeCode: 'RCP-01')),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Tulis'), 250);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tulis'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      'Tambahkan daun ruku-ruku agar wangi.',
    );
    await tester.tap(find.text('Simpan Catatan'));
    await tester.pumpAndSettle();

    expect(find.text('Tambahkan daun ruku-ruku agar wangi.'), findsOneWidget);
    expect(notePosts.single['content'], 'Tambahkan daun ruku-ruku agar wangi.');
    notePosts.clear();

    // Geser kartu catatan ke kiri (Dismissible) -> hilang seketika, muncul SnackBar Batal.
    await tester.drag(
      find.text('Tambahkan daun ruku-ruku agar wangi.'),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tambahkan daun ruku-ruku agar wangi.'), findsNothing);
    expect(find.text('Batal'), findsOneWidget);

    // Tekan Batal pada SnackBar -> catatan kembali dan server tidak dikirimi hapus.
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.text('Tambahkan daun ruku-ruku agar wangi.'), findsOneWidget);
    expect(notePosts, isEmpty);
  });
}
