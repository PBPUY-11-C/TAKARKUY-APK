import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';
import 'package:takarkuy_apk/features/planner/data/plan_models.dart';
import 'package:takarkuy_apk/features/planner/screens/create_plan_page.dart';

import '../planner_fixtures.dart';

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1170, 2532);
    view.devicePixelRatio = 3;
  });
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.reset());

  /// Membuka form dari tombol di layar lain agar hasil `Navigator.pop` bisa diperiksa.
  Future<List<PlanDetail?>> pumpForm(WidgetTester tester, http.Response Function(http.Request) reply,
      {List<http.Request>? requests, AuthState? auth}) async {
    final results = <PlanDetail?>[];
    final api = ApiClient(
      client: MockClient((request) async {
        requests?.add(request);
        return reply(request);
      }),
      baseUrl: 'https://api.test',
    );
    final app = MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => results.add(
            await Navigator.push<PlanDetail>(context, MaterialPageRoute(builder: (_) => const CreatePlanPage())),
          ),
          child: const Text('buka'),
        ),
      ),
    );
    await tester.pumpWidget(Provider.value(
      value: api,
      child: auth == null ? app : ChangeNotifierProvider.value(value: auth, child: app),
    ));
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    return results;
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.text('Susun Rencana'));
    await tester.pumpAndSettle();
  }

  bool selected(WidgetTester tester, String label) =>
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

  testWidgets('satu halaman berisi semua isian tanpa langkah wizard', (tester) async {
    await pumpForm(tester, (_) => http.Response('{}', 200));

    for (final label in ['Total Budget', 'Durasi', 'Jumlah orang', 'Waktu makan', 'Target gizi', 'Karbohidrat']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Bahan yang dihindari (opsional)'), findsOneWidget);
    expect(find.text('Alergi dari profilmu otomatis aktif.'), findsOneWidget);
    expect(find.text('Lanjut'), findsNothing);
  });

  testWidgets('anggaran menghitung per orang per hari secara langsung dan pilihan cepat mengisi budget', (tester) async {
    await pumpForm(tester, (_) => http.Response('{}', 200));

    expect(find.text('≈ Rp 25.000 / orang / hari'), findsOneWidget);
    await tester.tap(find.text('100rb'));
    await tester.pump();
    expect(find.widgetWithText(TextField, '100.000'), findsOneWidget);
    expect(find.text('≈ Rp 16.666 / orang / hari'), findsOneWidget);

    await tester.tap(find.text('4'));
    await tester.pump();
    expect(find.text('4 hari'), findsOneWidget);
    expect(find.text('≈ Rp 12.500 / orang / hari'), findsOneWidget);
  });

  testWidgets('memilih target lain melepas Seimbang, dan sebaliknya', (tester) async {
    await pumpForm(tester, (_) => http.Response('{}', 200));

    await tapVisible(tester, find.text('Tinggi Protein'));
    expect(selected(tester, 'Seimbang'), isFalse);
    expect(selected(tester, 'Tinggi Protein'), isTrue);

    await tapVisible(tester, find.text('Seimbang'));
    expect(selected(tester, 'Seimbang'), isTrue);
    expect(selected(tester, 'Tinggi Protein'), isFalse);
  });

  testWidgets('bahan dihindari menolak koma di dalam satu bahan', (tester) async {
    await pumpForm(tester, (_) => http.Response('{}', 200));

    final field = find.widgetWithText(TextField, 'Tambah bahan…');
    await tester.ensureVisible(field);
    await tester.enterText(field, 'udang, kacang');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Satu bahan per isian, tanpa koma.'), findsOneWidget);

    await tester.enterText(field, 'Petai');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Petai'), findsOneWidget);
  });

  testWidgets('isian awal diambil dari preferensi profil Akun', (tester) async {
    final auth = AuthState(ApiClient(baseUrl: 'https://api.test'))
      ..profile = {
        'preferences': {
          'targets': ['tinggi_protein'],
          'meal_types': ['makan_malam'],
          'servings': 4,
          'allergens': [],
          'avoided_ingredients': [
            {'code': 'ING-PETAI', 'name': 'Petai'},
          ],
          'halal_only': true,
        },
      };
    await pumpForm(tester, (_) => http.Response('{}', 200), auth: auth);

    expect(find.text('4 orang'), findsOneWidget);
    expect(selected(tester, 'Tinggi Protein'), isTrue);
    expect(selected(tester, 'Seimbang'), isFalse);
    expect(selected(tester, 'Sarapan'), isFalse);
    expect(selected(tester, 'Makan Malam'), isTrue);
    expect(find.widgetWithText(InputChip, 'Petai'), findsOneWidget);
  });

  testWidgets('Susun rencana mengirim isian dan menutup form dengan hasilnya', (tester) async {
    final requests = <http.Request>[];
    final results = await pumpForm(tester, (_) => http.Response(jsonEncode(detailJson), 201), requests: requests);

    await submit(tester);

    expect(requests.single.method, 'POST');
    expect(results.single!.summary.title, 'Rencana Makan Saya');
    expect(find.byType(CreatePlanPage), findsNothing);
  });

  testWidgets('budget kurang menampilkan pesan dan saran dari server, form tetap terbuka', (tester) async {
    await pumpForm(
      tester,
      (_) => http.Response(
        jsonEncode({
          'error': 'Budget belum cukup untuk menu ini.',
          'result': {'minimum_budget': 182500, 'feasible_days': 2, 'feasible_servings': 1},
        }),
        400,
      ),
    );

    await submit(tester);

    expect(find.text('Budget belum cukup untuk menu ini.'), findsOneWidget);
    expect(find.text('Naikkan budget ke Rp 182.500'), findsOneWidget);
    expect(find.text('Atau kurangi jadi 2 hari'), findsOneWidget);
    expect(find.text('Atau kurangi jadi 1 orang'), findsOneWidget);
    expect(find.byType(CreatePlanPage), findsOneWidget);
  });

  testWidgets('draft lama memunculkan dialog; Ganti draft mengirim ulang dengan persetujuan', (tester) async {
    var posts = 0;
    final requests = <http.Request>[];
    final results = await pumpForm(tester, (request) {
      if (request.method == 'GET') return http.Response(jsonEncode([summaryJson]), 200);
      posts++;
      return posts == 1
          ? http.Response(jsonEncode({'error': 'Setujui penggantian draft.'}), 409)
          : http.Response(jsonEncode(detailJson), 201);
    }, requests: requests);

    await submit(tester);
    expect(find.text('Ganti draft lama?'), findsOneWidget);

    await tester.tap(find.text('Ganti Draft'));
    await tester.pumpAndSettle();

    expect((jsonDecode(requests.last.body) as Map)['replace_draft'], isTrue);
    expect(results.single, isNotNull);
  });

  testWidgets('409 konflik halal tanpa draft lama menampilkan pesannya, bukan dialog ganti draft', (tester) async {
    await pumpForm(tester, (request) {
      if (request.method == 'GET') return http.Response('[]', 200);
      return http.Response(jsonEncode({'error': 'Menu tidak sesuai preferensi halal terbaru.'}), 409);
    });

    await submit(tester);

    expect(find.text('Ganti draft lama?'), findsNothing);
    expect(find.text('Menu tidak sesuai preferensi halal terbaru.'), findsOneWidget);
  });

  testWidgets('Singkong bisa dipilih dan bahan yang belum ditekan + ikut dihindari', (tester) async {
    final requests = <http.Request>[];
    await pumpForm(tester, (_) => http.Response(jsonEncode(detailJson), 201), requests: requests);

    expect(find.text('Jagung'), findsOneWidget);
    await tapVisible(tester, find.text('Singkong'));
    await tester.ensureVisible(find.byType(TextField).last);
    await tester.enterText(find.byType(TextField).last, 'Petai');
    await submit(tester);

    final body = jsonDecode(requests.last.body) as Map<String, dynamic>;
    expect(body['rice'], 'singkong');
    expect(body['exclude_ingredients'].toString(), contains('Petai'));
  });
}
