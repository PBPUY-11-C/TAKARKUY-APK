import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/features/pantry/data/pantry_repository.dart';
import 'package:takarkuy_apk/features/pantry/pantry_page.dart';
import 'package:takarkuy_apk/features/pantry/widgets/pantry_card.dart';

final testToday = DateTime(2026, 11, 23);

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

List<PantryItem> sampleItems(DateTime today) {
  DateTime? inDays(int? n) => n == null
      ? null
      : DateTime(today.year, today.month, today.day).add(Duration(days: n));
  PantryItem i(
    String id,
    String name,
    double q,
    String cat,
    String loc,
    int? days,
  ) => PantryItem(
    id: id,
    name: name,
    quantity: q,
    category: cat,
    location: loc,
    expiresOn: inDays(days),
    daysRemaining: days,
    expiryStatus: days == null
        ? 'unknown'
        : days < 0
        ? 'expired'
        : days <= 7
        ? 'soon'
        : 'ok',
  );
  return [
    i('1', 'Daging Ayam', 620, 'Daging & Seafood', 'Kulkas', 1),
    i('2', 'Jagung Manis', 120, 'Sayur & Buah', 'Kulkas', 60),
    i('3', 'Bihun', 300, 'Beras & Karbohidrat', 'Suhu Ruang', null),
    i('4', 'Susu Basi', 1, 'Lainnya', 'Kulkas', -2),
  ];
}

PantryRepository repositoryReplying(
  http.Response Function(http.Request request) reply,
) => PantryRepository(
  ApiClient(
    client: MockClient((request) async => reply(request)),
    baseUrl: 'https://api.test',
  ),
);

PantryRepository fakeRepository(
  List<PantryItem> items, {
  List<http.Request>? log,
}) {
  return repositoryReplying((request) {
    log?.add(request);
    if (request.method == 'GET' && request.url.path == '/api/pantry/items/') {
      return _json([for (final it in items) it.toJson()]);
    }
    if (request.method == 'GET' && request.url.path.endsWith('/movements/')) {
      return _json({
        'movements': [
          {
            'kind': 'Masuk',
            'before': '0',
            'after': '620',
            'created_at': '2026-11-22T09:00:00Z',
            'snapshot': <String, dynamic>{},
          },
        ],
      });
    }
    if (request.method == 'GET' && request.url.path == '/api/pantry/recipes/') {
      return _json({
        'servings': 2,
        'recipes': [
          {
            'recipe_code': 'RCP-SUP',
            'name': 'Sup Ayam Jagung',
            'complete': true,
            'max_servings': 3,
            'soon': true,
            'coverage': 1.0,
            'available': 2,
            'missing_ingredients': 0,
            'missing': const [],
            'unknown_expiry': false,
          },
        ],
      });
    }

    final match = RegExp(
      r'/items/([^/]+)/(update|delete)/$',
    ).firstMatch(request.url.path);
    if (match?.group(2) == 'update') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final current = items.firstWhere((it) => it.id == match!.group(1)).toJson();
      return _json({
        'saved': true,
        'version': (body['version'] as int) + 1,
        'location': body['location'] ?? current['location'],
        'estimated_expires_on': body.containsKey('estimated_expires_on')
            ? body['estimated_expires_on'] ?? ''
            : current['estimated_expires_on'] ?? '',
        'expiry_source': 'manual',
        'message': 'Tersimpan.',
      });
    }
    if (match?.group(2) == 'delete') return _json({'deleted': true});
    return _json({'saved': 1, 'ids': [99]}, 201);
  });
}

Future<void> openPage(
  WidgetTester tester, {
  List<PantryItem>? items,
  DateTime? today,
  List<http.Request>? log,
  bool reduced = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  usePhoneScreen(tester);
  final now = today ?? testToday;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData.fromView(
        tester.view,
      ).copyWith(disableAnimations: reduced),
      child: MaterialApp(
        home: PantryPage(
          repository: fakeRepository(items ?? sampleItems(now), log: log),
          clock: () => now,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('tampilan awal & filter pill', () {
    testWidgets('menampilkan tombol Pindai Struk, Input Manual, Ide Menu, dan filter pill', (
      tester,
    ) async {
      await openPage(tester);

      expect(find.text('Stok Dapur'), findsOneWidget);
      expect(find.text('Pindai Struk'), findsOneWidget);
      expect(find.text('Input Manual'), findsOneWidget);
      expect(find.text('Ide Menu →'), findsOneWidget);
      expect(find.text('Semua (4)'), findsOneWidget);
      expect(find.text('Segera Habis (1)'), findsOneWidget);
      expect(find.text('Kedaluwarsa (1)'), findsOneWidget);
      expect(find.text('Belum Tahu (1)'), findsOneWidget);
    });

    testWidgets('filter pill Segera Habis benar-benar menyaring daftar', (
      tester,
    ) async {
      await openPage(tester);

      await tester.tap(find.text('Segera Habis (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Daging Ayam'), findsOneWidget);
      expect(find.text('Jagung Manis'), findsNothing);
      expect(find.text('Bihun'), findsNothing);
      expect(find.text('Susu Basi'), findsNothing);
    });

    testWidgets('tombol urut berganti ke Nama A-Z lalu kembali', (tester) async {
      await openPage(tester);

      await tester.tap(find.textContaining('Urut:'));
      await tester.pump();
      expect(find.text('Urut: Nama A-Z'), findsOneWidget);

      final bihun = tester.getTopLeft(find.text('Bihun')).dy;
      final dagingAyam = tester.getTopLeft(find.text('Daging Ayam')).dy;
      expect(bihun, lessThan(dagingAyam));
    });
  });

  group('fitur baru: Riwayat Stok & Ide Menu', () {
    testWidgets('tombol Riwayat membuka sheet pergerakan stok', (tester) async {
      await openPage(tester);

      await tester.tap(find.text('Riwayat').first);
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Stok'), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('0 → 620'), findsOneWidget);
    });

    testWidgets('tombol Ide Menu membuka sheet rekomendasi resep dari stok', (
      tester,
    ) async {
      await openPage(tester);

      await tester.tap(find.text('Ide Menu →'));
      await tester.pumpAndSettle();

      expect(find.text('Ide Menu dari Stok'), findsOneWidget);
      expect(find.text('Sup Ayam Jagung'), findsOneWidget);
      expect(find.text('Semua bahan tersedia'), findsOneWidget);
    });
  });

  group('edit, hapus, dan geser untuk hapus', () {
    testWidgets('geser ke kiri menyembunyikan kartu yang digeser dan menampilkan Batal', (
      tester,
    ) async {
      final log = <http.Request>[];
      await openPage(tester, log: log);
      const targetName = 'Daging Ayam';

      await tester.drag(find.text(targetName), const Offset(-600, 0));
      await tester.pumpAndSettle();

      expect(find.text(targetName), findsNothing);
      expect(find.text('Batal'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(
        log.where((r) => r.url.path.endsWith('/delete/')),
        hasLength(1),
      );
    });

    testWidgets('tombol Batal di SnackBar membatalkan hapus tanpa mengirim request', (
      tester,
    ) async {
      final log = <http.Request>[];
      await openPage(tester, log: log);
      const targetName = 'Daging Ayam';

      await tester.drag(find.text(targetName), const Offset(-600, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));

      expect(find.text(targetName), findsOneWidget);
      expect(log.where((r) => r.url.path.endsWith('/delete/')), isEmpty);
    });
  });

  group('motion (Wave 3)', () {
    const allList = ValueKey(StockFilter.all);
    const soonList = ValueKey(StockFilter.expiringSoon);

    testWidgets('setiap PantryCard dibungkus StaggeredFadeSlide', (
      tester,
    ) async {
      await openPage(tester);
      expect(
        find.ancestor(
          of: find.byType(PantryCard),
          matching: find.byType(StaggeredFadeSlide),
        ),
        findsNWidgets(4),
      );
    });

    testWidgets('ganti filter memudar silang lalu tenang', (tester) async {
      await openPage(tester);

      await tester.tap(find.text('Segera Habis (1)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byKey(allList), findsOneWidget); // daftar lama sedang keluar
      expect(find.byKey(soonList), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byKey(allList), findsNothing);
      expect(find.byKey(soonList), findsOneWidget);
      expect(find.text('Jagung Manis'), findsNothing);
    });

    testWidgets('gerakan dikurangi: filter langsung berganti', (tester) async {
      await openPage(tester, reduced: true);

      await tester.tap(find.text('Segera Habis (1)'));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(allList), findsNothing);
      expect(find.byKey(soonList), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(StaggeredFadeSlide),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });
  });
}
