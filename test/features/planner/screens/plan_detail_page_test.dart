import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/features/planner/screens/plan_detail_page.dart';

import '../planner_fixtures.dart';

/// Rute bernama yang dibuka lewat openRoute (tanpa go_router di tes).
final _pushed = <String?>[];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _pushed.clear();
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1170, 2532);
    view.devicePixelRatio = 3;
  });
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.reset());

  /// Membuka detail lewat tombol supaya hasil `Navigator.pop` (true bila dihapus) bisa diperiksa.
  Future<List<Object?>> pumpDetail(WidgetTester tester, http.Response Function(http.Request) reply,
      {List<http.Request>? requests}) async {
    final results = <Object?>[];
    final api = ApiClient(
      client: MockClient((request) async {
        requests?.add(request);
        return reply(request);
      }),
      baseUrl: 'https://api.test',
    );
    await tester.pumpWidget(Provider.value(
      value: api,
      child: MaterialApp(
        onGenerateRoute: (settings) {
          _pushed.add(settings.name);
          return MaterialPageRoute(builder: (_) => const Scaffold(body: Text('halaman resep')));
        },
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PlanDetailPage(planId: 'f485e609-87f8-4ac3-bc2d-c0f5d3c51c76')),
            )),
            child: const Text('buka'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    return results;
  }

  http.Response ok(Object body) => http.Response(jsonEncode(body), 200);

  testWidgets('tab Jadwal menampilkan ringkasan budget dan menu hari pertama', (tester) async {
    await pumpDetail(tester, (_) => ok(detailJson));

    expect(find.text('Rencana Makan Saya'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('Rp 120.000'), findsOneWidget);
    expect(find.text('/ Rp 150.000'), findsOneWidget);
    expect(find.text('Dalam Budget'), findsOneWidget);
    expect(find.text('Sisa Rp 30.000'), findsOneWidget);
    expect(find.text('Kamis, 26 Nov 2026'), findsOneWidget);
    expect(find.text('Nasi Goreng Telur Pakcoy'), findsOneWidget);
    expect(find.text('Rp 6.300 - 345 kkal/porsi'), findsOneWidget);
  });

  testWidgets('mengetuk kartu menu membuka detail resepnya', (tester) async {
    await pumpDetail(tester, (_) => ok(detailJson));

    await tester.tap(find.text('Nasi Goreng Telur Pakcoy'));
    await tester.pumpAndSettle();

    expect(_pushed, [AppRoutes.resepDetail('RCP-MVP-054')]);
    expect(find.text('halaman resep'), findsOneWidget);
  });

  testWidgets('tab Belanja menampilkan pembulatan Rp500 agar totalnya sama dengan kartu budget', (tester) async {
    await pumpDetail(tester, (_) => ok({...detailJson, 'total': 4000}));

    await tester.tap(find.text('Belanja'));
    await tester.pumpAndSettle();

    expect(find.text('Estimasi (dibulatkan)'), findsOneWidget);
    expect(find.text('Rp 500'), findsOneWidget);
    // Total di kartu budget dan di bawah daftar belanja.
    expect(find.text('Rp 4.000'), findsNWidgets(2));
  });

  testWidgets('tab Belanja menutup kelompok bahan di awal dan membuka saat diketuk', (tester) async {
    await pumpDetail(tester, (_) => ok(detailJson));

    await tester.tap(find.text('Belanja'));
    await tester.pumpAndSettle();
    expect(find.text('Bumbu'), findsOneWidget);
    expect(find.textContaining('2 bahan'), findsWidgets);
    expect(find.textContaining('Rp 3.500'), findsWidgets);
    expect(find.text('Bawang Merah'), findsNothing);

    await tester.tap(find.text('Bumbu'));
    await tester.pumpAndSettle();
    expect(find.text('Bawang Merah'), findsOneWidget);
    expect(find.textContaining('35 g'), findsOneWidget);
  });

  testWidgets('tab Gizi menampilkan empat cincin terhadap acuan harian', (tester) async {
    await pumpDetail(tester, (_) => ok(detailJson));

    await tester.tap(find.text('Gizi'));
    await tester.pumpAndSettle();

    expect(find.text('1072'), findsOneWidget);
    expect(find.text('50% dari 2150 kkal'), findsOneWidget);
    expect(find.text('102% dari 60 g'), findsOneWidget);
    expect(find.text('53% dari 325 g'), findsOneWidget);
    expect(find.text('33% dari 67 g'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Energi 1072 kkal')), findsOneWidget);
  });

  testWidgets('Simpan rencana membuka lembar simpan lalu menyimpan judul baru', (tester) async {
    final requests = <http.Request>[];
    await pumpDetail(tester, (request) {
      if (request.method == 'POST') {
        return ok({...detailJson, 'id': 'saved-1', 'status': 'saved', 'title': 'Minggu ini'});
      }
      return ok(detailJson);
    }, requests: requests);

    await tester.tap(find.text('Simpan Rencana'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Rencana Makan Saya'), 'Minggu ini');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(requests.last.url.path, endsWith('/save/'));
    expect((jsonDecode(requests.last.body) as Map)['title'], 'Minggu ini');
    expect(find.text('Rencana tersimpan.'), findsOneWidget);
    expect(find.text('Tersimpan'), findsOneWidget);
    expect(find.text('Minggu ini'), findsOneWidget);
  });

  testWidgets('Hapus rencana meminta konfirmasi lalu menutup halaman', (tester) async {
    final requests = <http.Request>[];
    final results = await pumpDetail(
      tester,
      (request) => request.method == 'DELETE' ? ok({'deleted': true}) : ok(detailJson),
      requests: requests,
    );

    await tester.tap(find.byTooltip('Pilihan lain'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus Rencana'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus rencana ini?'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(requests.last.method, 'DELETE');
    expect(results.single, isTrue);
    expect(find.byType(PlanDetailPage), findsNothing);
  });

  testWidgets('gagal memuat menampilkan Coba lagi', (tester) async {
    var calls = 0;
    await pumpDetail(tester, (_) => calls++ == 0 ? throw http.ClientException('offline') : ok(detailJson));

    expect(find.textContaining('Gagal terhubung'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Nasi Goreng Telur Pakcoy'), findsOneWidget);
  });

  testWidgets('lembar simpan rencana tersimpan berjudul Ubah judul & tanggal', (tester) async {
    await pumpDetail(tester, (_) => ok({...detailJson, 'status': 'saved'}));

    await tester.tap(find.byTooltip('Edit Judul & Tanggal'));
    await tester.pumpAndSettle();

    final sheet = find.byType(BottomSheet);
    expect(find.descendant(of: sheet, matching: find.text('Edit Judul & Tanggal')), findsOneWidget);
    expect(find.descendant(of: sheet, matching: find.text('Simpan Rencana')), findsNothing);
  });

  testWidgets('pesan gagal simpan hilang saat lembar simpan dibuka ulang', (tester) async {
    await pumpDetail(tester, (_) => ok(detailJson));

    await tester.tap(find.text('Simpan Rencana'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Rencana Makan Saya'), '   ');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Judul rencana wajib diisi.'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Rencana'));
    await tester.pumpAndSettle();

    expect(find.text('Judul rencana wajib diisi.'), findsNothing);
  });

  testWidgets('pemilih tanggal mulai tidak menawarkan tanggal yang sudah lewat', (tester) async {
    // Tanggal mulai fixture (26 Nov 2026) sudah lewat.
    await pumpDetail(tester, (_) => ok(detailJson));

    await tester.tap(find.text('Simpan Rencana'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Mulai '));
    await tester.pumpAndSettle();

    final today = DateUtils.dateOnly(DateTime.now());
    final picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
    expect(picker.firstDate, today);
    expect(picker.initialDate!.isBefore(today), isFalse);
  });

  group('animasi', () {
    final budgetBar = find.byWidgetPredicate(
      (widget) => widget is LinearProgressIndicator && widget.semanticsLabel == 'Budget terpakai',
    );
    double barValue(WidgetTester tester) => tester.widget<LinearProgressIndicator>(budgetBar).value!;

    /// Memasang detail tanpa menunggu animasi selesai, sampai kartu budget pertama kali tampil.
    Future<void> pumpUntilBudget(WidgetTester tester, {bool reduced = false}) async {
      final api = ApiClient(client: MockClient((_) async => ok(detailJson)), baseUrl: 'https://api.test');
      await tester.pumpWidget(Provider.value(
        value: api,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
          home: const PlanDetailPage(planId: 'f485e609-87f8-4ac3-bc2d-c0f5d3c51c76'),
        ),
      ));
      for (var i = 0; i < 10 && budgetBar.evaluate().isEmpty; i++) {
        await tester.pump();
      }
    }

    testWidgets('bar budget mengisi mulus dari 0 ke rasio terpakai', (tester) async {
      await pumpUntilBudget(tester);
      expect(barValue(tester), 0);
      await tester.pump(const Duration(milliseconds: 300));
      expect(barValue(tester), allOf(greaterThan(0), lessThan(0.8)));
      await tester.pumpAndSettle();
      // Rp 120.000 dari budget Rp 150.000.
      expect(barValue(tester), closeTo(0.8, 1e-9));
    });

    testWidgets('gerakan dikurangi: bar budget langsung penuh di rasio', (tester) async {
      await pumpUntilBudget(tester, reduced: true);
      expect(barValue(tester), closeTo(0.8, 1e-9));
    });

    testWidgets('pindah tab memudar ke isi baru lalu menetap', (tester) async {
      await pumpDetail(tester, (_) => ok(detailJson));
      expect(find.byType(TakarAnimatedSwitcher), findsWidgets);

      await tester.tap(find.text('Belanja'));
      await tester.pump(const Duration(milliseconds: 100));
      // Di tengah transisi isi lama dan baru sama-sama ada.
      expect(find.text('Nasi Goreng Telur Pakcoy'), findsOneWidget);
      expect(find.text('Bumbu'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('Nasi Goreng Telur Pakcoy'), findsNothing);
      expect(find.text('Bumbu'), findsOneWidget);
    });

    testWidgets('kartu menu harian masuk bertahap', (tester) async {
      await pumpDetail(tester, (_) => ok(detailJson));
      final cards = find.byType(StaggeredFadeSlide);
      expect(cards, findsNWidgets(2));
      expect(tester.widgetList<StaggeredFadeSlide>(cards).map((card) => card.index), [0, 1]);
    });
  });

  testWidgets('centang belanja tetap ada setelah dibuka ulang, tetapi tidak ikut ke draft pengganti', (tester) async {
    Future<void> openList([Map<String, dynamic> plan = detailJson]) async {
      await pumpDetail(tester, (_) => ok(plan));
      await tester.tap(find.text('Belanja'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bumbu'));
      await tester.pumpAndSettle();
    }

    TextDecoration? decoration() => tester.widget<Text>(find.text('Bawang Merah')).style?.decoration;
    await openList();
    expect(decoration(), isNot(TextDecoration.lineThrough));
    await tester.tap(find.text('Bawang Merah'));
    await tester.pumpAndSettle();
    expect(decoration(), TextDecoration.lineThrough);

    await tester.pumpWidget(const SizedBox());
    await openList();
    expect(decoration(), TextDecoration.lineThrough);

    await tester.pumpWidget(const SizedBox());
    await openList({...detailJson, 'version': 2});
    expect(decoration(), isNot(TextDecoration.lineThrough));
  });

  testWidgets('centang belanja ikut terbawa saat draft disimpan', (tester) async {
    await pumpDetail(
      tester,
      (request) => ok(
        request.method == 'POST' ? {...detailJson, 'id': 'saved-1', 'status': 'saved'} : detailJson,
      ),
    );
    await tester.tap(find.text('Belanja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bumbu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bawang Merah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Rencana').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getStringList('takarkuy.planner.checked.saved-1'), ['Bumbu:Bawang Merah']);
  });

  testWidgets('tombol Sudah dimasak dan Batal masak memanggil endpoint cook', (tester) async {
    var cooked = false;
    final calls = <(String, String)>[];
    Map<String, dynamic> savedPlan() => {
          ...detailJson,
          'status': 'saved',
          'result': {
            ...(detailJson['result'] as Map<String, dynamic>),
            'schedule': [
              {
                'number': 1,
                'calories': 1293,
                'protein': 65,
                'meals': [
                  {
                    'type': 'sarapan',
                    'label': 'Pagi',
                    'recipe_code': 'RCP-MVP-054',
                    'name': 'Nasi Goreng Telur Pakcoy',
                    'cost': 6300,
                    'calories': 345,
                    'servings': 2,
                    'slot_id': 42,
                    'status': cooked ? 'cooked' : 'planned',
                    'can_cook': !cooked,
                    'can_undo': cooked,
                  },
                ],
              },
            ],
          },
        };

    await pumpDetail(tester, (request) {
      calls.add((request.method, request.url.path));
      if (request.url.path == '/api/planner/meals/42/cook/') {
        if (request.method == 'POST') {
          cooked = true;
          return ok({
            'slot_id': 42,
            'plan_id': summaryJson['id'],
            'status': 'cooked',
            'used': [],
            'short': [],
          });
        }
        cooked = false;
        return ok({'slot_id': 42, 'plan_id': summaryJson['id'], 'status': 'planned'});
      }
      return ok(savedPlan());
    });

    await tester.tap(find.text('Sudah dimasak'));
    await tester.pumpAndSettle();
    expect(calls, contains(('POST', '/api/planner/meals/42/cook/')));
    expect(find.text('Batal masak'), findsOneWidget);
    expect(find.text('Sudah dimasak! Stok dapur diperbarui.'), findsOneWidget);

    // Biarkan snackbar hilang otomatis (4 detik) sebelum mengetuk tombol Batal masak.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Batal masak'));
    await tester.pumpAndSettle();
    expect(calls, contains(('DELETE', '/api/planner/meals/42/cook/')));
    expect(find.text('Sudah dimasak'), findsOneWidget);
  });

  testWidgets('Ganti Menu membuka lembar alternatif, pratinjau, lalu menerapkan perubahan', (tester) async {
    var swapped = false;
    final calls = <(String, String)>[];

    Map<String, dynamic> currentPlan() => {
          ...detailJson,
          'result': {
            ...(detailJson['result'] as Map<String, dynamic>),
            'schedule': [
              {
                'number': 1,
                'calories': 1293,
                'protein': 65,
                'meals': [
                  {
                    'type': 'sarapan',
                    'label': 'Pagi',
                    'recipe_code': swapped ? 'RCP-ALT-01' : 'RCP-MVP-054',
                    'name': swapped ? 'Bubur Ayam Kampung' : 'Nasi Goreng Telur Pakcoy',
                    'cost': swapped ? 5500 : 6300,
                    'calories': 345,
                    'servings': 2,
                  },
                ],
              },
            ],
          },
        };

    await pumpDetail(tester, (request) {
      calls.add((request.method, request.url.path));
      if (request.url.path.endsWith('/alternatives/')) {
        return ok({
          'version': 1,
          'recipes': [
            {'recipe_code': 'RCP-ALT-01', 'name': 'Bubur Ayam Kampung', 'delta': -800},
          ],
        });
      }
      if (request.url.path.endsWith('/preview/')) {
        return ok({
          'id': 'prev-123',
          'apply_url': '/api/planner/previews/prev-123/apply/',
          'before': 120000,
          'after': 119200,
          'delta': -800,
          'budget': 150000,
          'over_budget': 0,
          'title': 'Rencana Makan Saya',
        });
      }
      if (request.url.path == '/api/planner/previews/prev-123/apply/') {
        swapped = true;
        return ok(currentPlan());
      }
      return ok(currentPlan());
    });

    await tester.tap(find.text('Ganti Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Bubur Ayam Kampung'), findsOneWidget);
    expect(find.text('Hemat Rp 800'), findsOneWidget);

    await tester.tap(find.text('Bubur Ayam Kampung'));
    await tester.pumpAndSettle();
    expect(find.text('Pratinjau Perubahan'), findsOneWidget);
    expect(find.text('Terapkan Perubahan'), findsOneWidget);

    await tester.tap(find.text('Terapkan Perubahan'));
    await tester.pumpAndSettle();

    expect(calls.map((c) => c.$2), containsAll([
      endsWith('/alternatives/'),
      endsWith('/preview/'),
      '/api/planner/previews/prev-123/apply/',
    ]));
    expect(find.text('Bubur Ayam Kampung'), findsOneWidget);
  });

  testWidgets('tab Belanja rencana tersimpan dapat memasukkan belanjaan ke Dapurku', (tester) async {
    var added = false;
    Map<String, dynamic>? sentBody;

    Map<String, dynamic> savedPlan() => {
          ...detailJson,
          'status': 'saved',
          'result': {
            ...(detailJson['result'] as Map<String, dynamic>),
            'shopping_groups': [
              {
                'name': 'Bumbu',
                'items': [
                  {
                    'ingredient_code': 'ING-BAWANG-MERAH',
                    'name': 'Bawang Merah',
                    'quantity': 35,
                    'cost': 1200,
                    'net_cost': 1200,
                    'to_buy': 35,
                    'added_to_pantry': added,
                  },
                ],
              },
            ],
          },
        };

    await pumpDetail(tester, (request) {
      if (request.method == 'POST' && request.url.path.endsWith('/pantry/')) {
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        added = true;
        return http.Response(jsonEncode({'items': [{'id': 1}]}), 201);
      }
      return ok(savedPlan());
    });

    await tester.tap(find.text('Belanja'));
    await tester.pumpAndSettle();

    expect(find.text('Masukkan Belanjaan ke Dapurku'), findsOneWidget);
    await tester.tap(find.text('Masukkan Belanjaan ke Dapurku'));
    await tester.pumpAndSettle();

    expect(sentBody, isNotNull);
    expect(sentBody!['version'], 1);
    expect((sentBody!['items'] as List).single['ingredient_code'], 'ING-BAWANG-MERAH');
    expect(find.text('1 bahan belanjaan masuk ke Dapurku!'), findsOneWidget);
  });
}
