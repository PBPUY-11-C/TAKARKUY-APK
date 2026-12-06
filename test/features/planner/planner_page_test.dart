import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/features/planner/planner_format.dart';
import 'package:takarkuy_apk/features/planner/planner_page.dart';
import 'package:takarkuy_apk/features/planner/providers/planner_provider.dart';
import 'package:takarkuy_apk/features/planner/screens/create_plan_page.dart';
import 'package:takarkuy_apk/features/planner/screens/plan_detail_page.dart';
import 'package:takarkuy_apk/features/planner/widgets/plan_card.dart';

import 'planner_fixtures.dart';

final _saved = {...summaryJson, 'id': 'b2', 'title': 'Akhir Pekan', 'status': 'saved', 'version': 2};

/// Teks di dalam kartu rencana saja (pill filter juga bertuliskan "Draft" dan "Tersimpan").
Finder _inCard(String text) => find.descendant(of: find.byType(PlanCard), matching: find.text(text));

/// Memasang halaman Planner dengan server palsu; `reply` bisa diganti di tengah tes.
class _Harness {
  http.Response Function(http.Request request) reply = (_) => http.Response(jsonEncode([summaryJson, _saved]), 200);
  final requests = <http.Request>[];

  Future<void> pump(WidgetTester tester) async {
    final api = ApiClient(
      client: MockClient((request) async {
        requests.add(request);
        return reply(request);
      }),
      baseUrl: 'https://api.test',
    );
    await tester.pumpWidget(Provider.value(value: api, child: const MaterialApp(home: PlannerPage())));
    await tester.pumpAndSettle();
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('format rupiah dan tanggal mengikuti gaya web', () {
    expect(formatRupiah(133500), 'Rp 133.500');
    expect(formatRupiah(5500), 'Rp 5.500');
    expect(formatShortDate(DateTime(2026, 11, 25)), '25 Nov 2026');
  });

  testWidgets('menampilkan daftar Rencana Saya dari API', (tester) async {
    await _Harness().pump(tester);

    expect(find.text('Rencana Makan'), findsOneWidget);
    expect(find.text('Rencana Makan Saya'), findsOneWidget);
    expect(find.text('Akhir Pekan'), findsOneWidget);
    expect(_inCard('Draft'), findsOneWidget);
    expect(_inCard('Tersimpan'), findsOneWidget);
    expect(find.text('Rp 120.000'), findsNWidgets(2));
    expect(find.text('/ Rp 150.000'), findsNWidgets(2));
    expect(find.text('Detail'), findsNWidgets(2));
    // Tombol Simpan hanya untuk draft.
    expect(_inCard('Simpan'), findsOneWidget);
  });

  testWidgets('pill filter menyaring rencana Tersimpan dan Draft', (tester) async {
    await _Harness().pump(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Tersimpan'));
    await tester.pumpAndSettle();
    expect(find.text('Rencana Makan Saya'), findsNothing);
    expect(find.text('Akhir Pekan'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Draft'));
    await tester.pumpAndSettle();
    expect(find.text('Rencana Makan Saya'), findsOneWidget);
    expect(find.text('Akhir Pekan'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await tester.pumpAndSettle();
    expect(find.byType(PlanCard), findsNWidgets(2));
  });

  testWidgets('tombol Simpan di kartu draft membuka lembar simpan rencana', (tester) async {
    final harness = _Harness()
      ..reply = (request) => http.Response(
            jsonEncode(request.url.path == '/api/planner/plans/' ? [summaryJson, _saved] : detailJson),
            200,
          );
    await harness.pump(tester);

    await tester.tap(_inCard('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Simpan rencana'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Rencana Makan Saya'), findsOneWidget);
  });

  testWidgets('daftar kosong mengajak membuat rencana', (tester) async {
    final harness = _Harness()..reply = (_) => http.Response('[]', 200);
    await harness.pump(tester);

    expect(find.text('Belum ada rencana tersimpan.'), findsOneWidget);
  });

  testWidgets('gagal memuat menampilkan pesan dan Coba lagi memuat ulang', (tester) async {
    final harness = _Harness()..reply = (_) => throw http.ClientException('offline');
    await harness.pump(tester);
    expect(find.textContaining('Tidak bisa terhubung'), findsOneWidget);

    harness.reply = (_) => http.Response(jsonEncode([summaryJson]), 200);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Rencana Makan Saya'), findsOneWidget);
  });

  testWidgets('tanpa koneksi, daftar terakhir tampil dengan tanda offline', (tester) async {
    final harness = _Harness();
    await harness.pump(tester);
    harness.reply = (_) => throw http.ClientException('offline');
    await tester.pumpWidget(const SizedBox());
    await harness.pump(tester);

    expect(find.text('Rencana Makan Saya'), findsOneWidget);
    expect(find.textContaining('Offline'), findsOneWidget);
  });

  testWidgets('pencarian menyaring setelah pengguna berhenti mengetik', (tester) async {
    await _Harness().pump(tester);

    await tester.enterText(find.byType(TextField), 'akhir');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Rencana Makan Saya'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Rencana Makan Saya'), findsNothing);
    expect(find.text('Akhir Pekan'), findsOneWidget);
  });

  testWidgets('tombol + Buat membuka form Buat Rencana', (tester) async {
    await _Harness().pump(tester);

    await tester.tap(find.text('+ Buat'));
    await tester.pumpAndSettle();

    expect(find.byType(CreatePlanPage), findsOneWidget);
  });

  testWidgets('mengetuk kartu membuka hasil rencana', (tester) async {
    final harness = _Harness()
      ..reply = (request) => http.Response(
            jsonEncode(request.url.path == '/api/planner/plans/' ? [summaryJson] : detailJson),
            200,
          );
    await harness.pump(tester);

    await tester.tap(find.text('Rencana Makan Saya'));
    await tester.pumpAndSettle();

    expect(find.byType(PlanDetailPage), findsOneWidget);
    expect(harness.requests.last.url.path, '/api/planner/plans/${summaryJson['id']}/');
  });

  group('tablet (lebar 1194)', () {
    setUp(() {
      final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
      view.physicalSize = const Size(2388, 1668);
      view.devicePixelRatio = 2;
    });
    tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.reset());

    _Harness tabletHarness() => _Harness()
      ..reply = (request) => http.Response(
            jsonEncode(request.url.path == '/api/planner/plans/' ? [summaryJson, _saved] : detailJson),
            200,
          );

    testWidgets('daftar dan detail tampil berdampingan', (tester) async {
      await tabletHarness().pump(tester);

      expect(find.text('Rencana Makan Saya'), findsOneWidget);
      expect(find.text('Pilih rencana untuk melihat hasilnya.'), findsOneWidget);
    });

    testWidgets('mengetuk kartu membuka hasilnya di panel kanan tanpa pindah halaman', (tester) async {
      await tabletHarness().pump(tester);

      await tester.tap(find.text('Akhir Pekan'));
      await tester.pumpAndSettle();

      expect(find.byType(PlanDetailPage), findsNothing);
      expect(find.byType(PlanDetailPane), findsOneWidget);
      expect(find.text('Nasi Goreng Telur Pakcoy'), findsOneWidget);
      expect(find.text('+ Buat'), findsOneWidget);
    });

    testWidgets('menyimpan draft di panel kanan berpindah ke id baru dari server', (tester) async {
      final savedDraft = {...detailJson, 'id': 'saved-new', 'status': 'saved', 'title': 'Minggu ini', 'version': 1};
      final harness = _Harness()
        ..reply = (request) {
          final path = request.url.path;
          if (path == '/api/planner/plans/') return http.Response(jsonEncode([summaryJson, _saved]), 200);
          if (request.method == 'POST' || path.contains('saved-new')) {
            return http.Response(jsonEncode(savedDraft), 200);
          }
          return http.Response(jsonEncode(detailJson), 200);
        };
      await harness.pump(tester);

      await tester.tap(_inCard('Rencana Makan Saya'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan rencana'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Rencana Makan Saya'), 'Minggu ini');
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Simpan')));
      await tester.pumpAndSettle();

      expect(tester.widget<PlanDetailPane>(find.byType(PlanDetailPane)).planId, 'saved-new');
      expect(harness.requests.where((r) => r.url.path == '/api/planner/plans/saved-new/'), isNotEmpty);
    });

    testWidgets('geser-hapus rencana yang sedang terbuka mengosongkan panel kanan', (tester) async {
      await tabletHarness().pump(tester);

      await tester.tap(_inCard('Akhir Pekan'));
      await tester.pumpAndSettle();
      expect(find.byType(PlanDetailPane), findsOneWidget);

      await tester.drag(_inCard('Akhir Pekan'), const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.byType(PlanDetailPane), findsNothing);
      expect(find.text('Pilih rencana untuk melihat hasilnya.'), findsOneWidget);
    });
  });

  testWidgets('geser kartu menghapusnya, dan Batal mengembalikannya tanpa mengirim apa pun', (tester) async {
    final harness = _Harness();
    await harness.pump(tester);

    await tester.drag(find.text('Rencana Makan Saya'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Rencana Makan Saya'), findsNothing);
    expect(find.text('Rencana dihapus.'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    await tester.pump(PlannerProvider.undoWindow);

    expect(find.text('Rencana Makan Saya'), findsOneWidget);
    expect(harness.requests.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('kartu rencana masuk bertahap: kartu kedua menyusul yang pertama', (tester) async {
    final api = ApiClient(
      client: MockClient((_) async => http.Response(jsonEncode([summaryJson, _saved]), 200)),
      baseUrl: 'https://api.test',
    );
    await tester.pumpWidget(Provider.value(value: api, child: const MaterialApp(home: PlannerPage())));
    for (var i = 0; i < 10 && find.byType(PlanCard).evaluate().isEmpty; i++) {
      await tester.pump();
    }
    double opacityOf(int index) => tester
        .widget<Opacity>(find
            .descendant(
              of: find.byWidgetPredicate((w) => w is StaggeredFadeSlide && w.index == index),
              matching: find.byType(Opacity),
            )
            .first)
        .opacity;

    expect(find.byType(StaggeredFadeSlide), findsNWidgets(2));
    await tester.pump(const Duration(milliseconds: 120));
    expect(opacityOf(1), lessThan(opacityOf(0)));
    await tester.pumpAndSettle();
    expect(opacityOf(0), 1);
    expect(opacityOf(1), 1);
  });
}
