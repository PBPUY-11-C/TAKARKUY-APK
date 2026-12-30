import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/planner/data/planner_repository.dart';
import 'package:takarkuy_apk/features/planner/providers/create_plan_provider.dart';

import '../planner_fixtures.dart';

class _Server {
  http.Response Function(http.Request request) reply = (_) => http.Response(jsonEncode(detailJson), 201);
  final requests = <http.Request>[];

  CreatePlanProvider provider({Map<String, dynamic>? preferences}) => CreatePlanProvider(
        PlannerRepository(ApiClient(
          client: MockClient((request) async {
            requests.add(request);
            return reply(request);
          }),
          baseUrl: 'https://api.test',
        )),
        preferences: preferences,
      );
}

void main() {
  test('isian awal sama dengan form web', () {
    final form = _Server().provider();

    expect(form.budget, 150000);
    expect(form.days, 3);
    expect(form.servings, 2);
    expect(form.mealTypes, {'sarapan', 'makan_siang', 'makan_malam'});
    expect(form.targets, {'seimbang'});
    expect(form.rice, 'nasi');
    expect(form.input.perPersonPerDay, 25000);
  });

  test('isian awal mengikuti preferensi profil Akun bila tersedia', () {
    final form = _Server().provider(preferences: {
      'targets': ['tinggi_protein', 'rendah_kalori'],
      'meal_types': ['sarapan', 'makan_malam'],
      'servings': 4,
      'allergens': ['udang'],
      'avoided_ingredients': [
        {'code': 'ING-PETAI', 'name': 'Petai'},
        {'code': 'ING-X', 'name': 'Jeroan, sapi'},
      ],
      'halal_only': true,
    });

    expect(form.servings, 4);
    expect(form.mealTypes, {'sarapan', 'makan_malam'});
    expect(form.targets, {'tinggi_protein', 'rendah_kalori'});
    // Koma dibuang seperti planner_defaults di web, karena koma adalah pemisah bahan.
    expect(form.exclusions, ['Petai', 'Jeroan sapi']);
  });

  test('preferensi kosong atau tidak dikenal tetap memakai isian awal web', () {
    final form = _Server().provider(preferences: {'targets': [], 'meal_types': ['brunch'], 'servings': 99});

    expect(form.servings, 2);
    expect(form.mealTypes, {'sarapan', 'makan_siang', 'makan_malam'});
    expect(form.targets, {'seimbang'});
  });

  test('Seimbang tidak bisa digabung dengan target gizi lain', () {
    final form = _Server().provider();

    form.toggleTarget('tinggi_protein');
    expect(form.targets, {'tinggi_protein'});
    form.toggleTarget('rendah_kalori');
    expect(form.targets, {'tinggi_protein', 'rendah_kalori'});
    form.toggleTarget('seimbang');
    expect(form.targets, {'seimbang'});
    form.toggleTarget('seimbang');
    expect(form.targets, isEmpty);
  });

  test('hari dibatasi 1 sampai 7 dan orang 1 sampai 10', () {
    final form = _Server().provider();

    for (var i = 0; i < 10; i++) {
      form.setDays(form.days + 1);
      form.changeServings(1);
    }
    expect((form.days, form.servings), (7, 10));
    for (var i = 0; i < 12; i++) {
      form.setDays(form.days - 1);
      form.changeServings(-1);
    }
    expect((form.days, form.servings), (1, 1));
  });

  test('budget di luar Rp 1 sampai Rp 100.000.000 ditolak tanpa memanggil server', () async {
    final server = _Server();
    final form = server.provider();

    form.setBudget(0);
    expect(await form.submit(), isNull);
    expect(form.submitError, 'Budget minimal Rp 1.');
    form.setBudget(100000001);
    expect(await form.submit(), isNull);
    expect(form.submitError, 'Budget maksimal Rp 100.000.000.');
    expect(server.requests, isEmpty);
  });

  test('waktu makan dan target gizi wajib dipilih sebelum dikirim', () async {
    final server = _Server();
    final form = server.provider();

    form.toggleTarget('seimbang');
    expect(await form.submit(), isNull);
    expect(form.submitError, 'Pilih minimal satu target gizi.');
    form.toggleTarget('tinggi_protein');
    for (final meal in ['sarapan', 'makan_siang', 'makan_malam']) {
      form.toggleMeal(meal);
    }
    expect(await form.submit(), isNull);
    expect(form.submitError, 'Pilih minimal satu waktu makan.');
    expect(server.requests, isEmpty);
    form.toggleMeal('makan_malam');
    expect(await form.submit(), isNotNull);
  });

  test('bahan dihindari dirapikan, tidak dobel, dan maksimal 10', () {
    final form = _Server().provider();

    expect(form.addExclusion('  Udang '), isNull);
    expect(form.addExclusion('udang'), 'Bahan itu sudah ada.');
    expect(form.addExclusion('   '), 'Nama bahan wajib diisi.');
    for (var i = 0; i < 9; i++) {
      form.addExclusion('bahan $i');
    }
    expect(form.addExclusion('satu lagi'), 'Maksimal 10 bahan.');
    expect(form.exclusions.first, 'Udang');
    form.removeExclusion('Udang');
    expect(form.exclusions.length, 9);
  });

  test('bahan dihindari tidak boleh berisi koma dan gabungannya maksimal 250 karakter', () {
    final form = _Server().provider();

    expect(form.addExclusion('udang, kacang'), 'Satu bahan per isian, tanpa koma.');
    expect(form.exclusions, isEmpty);
    for (var i = 0; i < 4; i++) {
      expect(form.addExclusion('${'a' * 55}$i'), isNull);
    }
    // 4 x 56 karakter + 3 pemisah ", " = 230; bahan 20 karakter membuat gabungannya 252.
    expect(form.addExclusion('b' * 20), 'Total bahan dihindari maksimal 250 karakter.');
    expect(form.addExclusion('b' * 18), isNull);
    expect(form.input.toJson()['exclude_ingredients'].length, 250);
  });

  test('submit mengirim isian dan mengembalikan rencana', () async {
    final server = _Server();
    final form = server.provider()..addExclusion('udang');

    final plan = await form.submit();

    expect(plan!.summary.title, 'Rencana Makan Saya');
    expect(jsonDecode(server.requests.single.body), {
      'budget': '150000',
      'days': 3,
      'servings': 2,
      'meal_types': ['sarapan', 'makan_siang', 'makan_malam'],
      'targets': ['seimbang'],
      'rice': 'nasi',
      'exclude_ingredients': 'udang',
    });
  });

  test('budget kurang (400) menyimpan pesan server tanpa rencana', () async {
    final server = _Server()..reply = (_) => http.Response(jsonEncode({'error': 'Budget belum cukup untuk menu ini.'}), 400);
    final form = server.provider();

    expect(await form.submit(), isNull);
    expect(form.submitError, 'Budget belum cukup untuk menu ini.');
    expect(form.needsReplaceConfirmation, isFalse);
    expect(form.shortfall, isNull);
  });

  test('budget kurang (400) membaca saran minimum budget, hari, dan orang dari server', () async {
    final server = _Server()
      ..reply = (_) => http.Response(
            jsonEncode({
              'error': 'Budget belum cukup untuk menu ini.',
              'result': {'minimum_budget': '182500', 'feasible_days': 2, 'feasible_servings': null},
            }),
            400,
          );
    final form = server.provider();

    expect(await form.submit(), isNull);
    expect(form.shortfall, (minimumBudget: 182500, feasibleDays: 2, feasibleServings: null));

    server.reply = (_) => http.Response(jsonEncode(detailJson), 201);
    expect(await form.submit(), isNotNull);
    expect(form.shortfall, isNull);
  });

  test('409 tanpa draft lama (mis. konflik halal) langsung menampilkan pesan, bukan dialog ganti draft', () async {
    final server = _Server();
    server.reply = (request) => request.method == 'GET'
        ? http.Response(jsonEncode([{...summaryJson, 'status': 'saved'}]), 200)
        : http.Response(jsonEncode({'error': 'Menu tidak sesuai preferensi halal terbaru.'}), 409);
    final form = server.provider();

    expect(await form.submit(), isNull);
    expect(form.needsReplaceConfirmation, isFalse);
    expect(form.submitError, 'Menu tidak sesuai preferensi halal terbaru.');
  });

  test('draft lama (409) meminta persetujuan, lalu mengganti draft itu', () async {
    final server = _Server();
    var posts = 0;
    server.reply = (request) {
      if (request.method == 'GET') return http.Response(jsonEncode([summaryJson]), 200);
      posts++;
      if (posts == 1) return http.Response(jsonEncode({'error': 'Setujui penggantian draft.'}), 409);
      return http.Response(jsonEncode(detailJson), 201);
    };
    final form = server.provider();

    expect(await form.submit(), isNull);
    expect(form.needsReplaceConfirmation, isTrue);

    final plan = await form.submit(replaceDraft: true);

    expect(plan, isNotNull);
    final body = jsonDecode(server.requests.last.body) as Map;
    expect(body['replace_draft'], isTrue);
    expect(body['replace_draft_id'], summaryJson['id']);
    expect(body['replace_draft_version'], summaryJson['version']);
    expect(form.needsReplaceConfirmation, isFalse);
  });

  test('form yang ditutup saat masih menyusun tidak memicu error', () async {
    final form = _Server().provider();
    final result = form.submit();
    form.dispose();
    expect(await result, isNotNull);
  });

  test('format input rupiah menambah titik ribuan dan membuang selain angka', () {
    const formatter = RupiahInputFormatter();
    TextEditingValue type(String text) =>
        formatter.formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));

    expect(type('150000').text, '150.000');
    expect(type('Rp 1a2b3').text, '123');
    expect(type('').text, '');
    expect(parseRupiah('150.000'), 150000);
    expect(parseRupiah(''), 0);
  });

  test('ketuk ganda Susun Rencana hanya mengirim satu permintaan', () async {
    final server = _Server();
    final form = server.provider();
    await Future.wait([form.submit(), form.submit()]);
    expect(server.requests, hasLength(1));
  });

  test('angka budget yang terlalu panjang tidak meluap', () {
    const before = TextEditingValue(text: '100.000.000');
    final after = RupiahInputFormatter().formatEditUpdate(
      before,
      const TextEditingValue(text: '99999999999999999999'),
    );
    expect(after, before);
  });
}
