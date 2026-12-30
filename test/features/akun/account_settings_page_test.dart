import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';
import 'package:takarkuy_apk/features/akun/screens/account_settings_page.dart';

Map<String, dynamic> profileWith({
  int version = 3,
  List<String> targets = const ['seimbang'],
  List<String> meals = const ['sarapan'],
  List<Map<String, String>> avoided = const [
    {'code': 'TEMPE', 'name': 'Tempe'},
  ],
  List<Map<String, String>> choices = const [
    {'ingredient_code': 'TEMPE', 'name': 'Tempe'},
    {'ingredient_code': 'WORTEL', 'name': 'Wortel'},
  ],
}) => {
  'full_name': 'Penakar',
  'username': 'penakar',
  'email': 'test@example.com',
  'avatar': 'chef',
  'version': version,
  'ingredient_choices': choices,
  'preferences': {
    'targets': targets,
    'meal_types': meals,
    'servings': 2,
    'allergens': <String>[],
    'avoided_ingredients': avoided,
  },
};

/// Halaman pengaturan dengan ApiClient + AuthState; [handler] menjawab setiap request.
Future<void> pumpSetting(
  WidgetTester tester,
  AccountSetting setting,
  Future<http.Response> Function(http.Request request) handler, {
  Map<String, dynamic>? profile,
}) async {
  SharedPreferences.setMockInitialValues({});
  final view = tester.view;
  view.physicalSize = const Size(1080, 2400);
  view.devicePixelRatio = 3;
  addTearDown(view.reset);
  final api = ApiClient(
    baseUrl: 'http://localhost:8000',
    client: MockClient(handler),
  );
  addTearDown(api.close);
  final auth = AuthState(api, token: 'test-token');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider.value(value: api),
        ChangeNotifierProvider.value(value: auth),
      ],
      child: MaterialApp(
        home: AccountSettingsPage(
          setting: setting,
          profile: profile ?? profileWith(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder inField(String key, String text) => find.descendant(
  of: find.byKey(ValueKey('account-$key')),
  matching: find.text(text),
);

http.Response json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

void main() {
  for (final setting in AccountSetting.values) {
    testWidgets('simpan ${setting.title} dengan token', (tester) async {
      http.Request? sent;
      await pumpSetting(tester, setting, (request) async {
        if (request.method != 'GET') sent = request;
        return json(profileWith(version: 4));
      });
      if (setting == AccountSetting.account) {
        final verification = find.text('Verifikasi perubahan email');
        expect(verification, findsNothing);
        await tester.enterText(
          find.byKey(const ValueKey('account-email')),
          'baru@example.com',
        );
        await tester.pumpAndSettle();
        expect(verification, findsOneWidget);
        await tapText(tester, 'Simpan Profil');
        expect(find.text('Wajib diisi.'), findsOneWidget);
        expect(sent, isNull);
        await tester.enterText(
          find.byKey(const ValueKey('account-current_password')),
          'SandiLama1!',
        );
        final carrot = find.bySemanticsLabel('Avatar Wortel');
        await tester.ensureVisible(carrot);
        await tester.tap(carrot);
        await tester.pumpAndSettle();
      }
      if (setting == AccountSetting.password) {
        final editors = find.byType(EditableText);
        const labels = [
          'kata sandi lama',
          'kata sandi baru',
          'konfirmasi kata sandi baru',
        ];
        for (var i = 0; i < labels.length; i++) {
          expect(
            tester.widget<EditableText>(editors.at(i)).obscureText,
            isTrue,
          );
          await tester.tap(find.byTooltip('Tampilkan ${labels[i]}'));
          await tester.pump();
          for (var j = 0; j < labels.length; j++) {
            expect(
              tester.widget<EditableText>(editors.at(j)).obscureText,
              j != i,
            );
          }
          await tester.tap(find.byTooltip('Sembunyikan ${labels[i]}'));
          await tester.pump();
        }
        // Aturan sandi cukup satu baris hint, tanpa deretan chip.
        expect(
          find.text('Minimal 8 karakter, dengan huruf kapital, angka & simbol.'),
          findsOneWidget,
        );
        expect(find.text('Kapital'), findsNothing);
        Finder field(String key) => find.byKey(ValueKey('account-$key'));
        await tester.enterText(field('old_password'), 'sandi-lama');
        await tester.enterText(field('new_password1'), 'lemah');
        await tester.enterText(field('new_password2'), 'beda');
        await tapText(tester, 'Simpan Kata Sandi');
        expect(find.text('Minimal 8 karakter.'), findsOneWidget);
        expect(find.text('Kata sandi belum cocok.'), findsOneWidget);
        expect(sent, isNull);
        await tester.enterText(field('new_password1'), 'TestBaru34!');
        await tester.enterText(field('new_password2'), 'TestBaru34!');
        await tester.pumpAndSettle();
        expect(find.text('Kata sandi belum cocok.'), findsNothing);
      }
      if (setting == AccountSetting.preferences) {
        expect(find.text('PRATINJAU REKOMENDASI'), findsOneWidget);
        // Tanpa perubahan, bar simpan belum muncul.
        expect(find.textContaining('perubahan'), findsNothing);
        for (final label in ['Tinggi Protein', 'Makan Siang', 'Telur']) {
          await tapText(tester, label);
        }
        for (var i = 0; i < 2; i++) {
          await tester.ensureVisible(find.byTooltip('Tambah porsi'));
          await tester.tap(find.byTooltip('Tambah porsi'));
          await tester.pumpAndSettle();
        }
        expect(
          find.text(
            'Menu Tinggi Protein - 4 orang - Sarapan, Makan Siang - Bebas Telur & Tempe - Halal',
          ),
          findsOneWidget,
        );
        final search = find.byKey(const ValueKey('avoided-search'));
        await tester.ensureVisible(search);
        await tester.enterText(search, 'wortel');
        await tester.pumpAndSettle();
        await tapText(tester, 'Tambah');
        final chip = find.widgetWithText(InputChip, 'Tempe');
        final remove = find.descendant(
          of: chip,
          matching: find.byTooltip('Hapus bahan'),
        );
        await tester.ensureVisible(remove);
        await tester.tap(remove);
        await tester.pumpAndSettle();
        expect(find.text('5 perubahan'), findsOneWidget);
      }
      await tapText(tester, switch (setting) {
        AccountSetting.preferences => 'Simpan',
        AccountSetting.password => 'Simpan Kata Sandi',
        AccountSetting.account => 'Simpan Profil',
      });
      expect(sent?.url.path, '/api/auth/${setting.endpoint}/');
      expect(
        sent?.method,
        setting == AccountSetting.password ? 'POST' : 'PATCH',
      );
      expect(sent?.headers['authorization'], 'Token test-token');
      final body = jsonDecode(sent!.body) as Map<String, dynamic>;
      switch (setting) {
        case AccountSetting.account:
          expect(body['avatar'], 'carrot');
          expect(body['email'], 'baru@example.com');
          expect(body['current_password'], 'SandiLama1!');
          expect(body['version'], 3);
        case AccountSetting.preferences:
          expect(body['servings'], 4);
          expect(body['targets'], ['tinggi_protein']);
          expect(body['meal_types'], ['sarapan', 'makan_siang']);
          expect(body['allergens'], ['telur']);
          expect(body['avoided_ingredients'], ['WORTEL']);
          expect(body['version'], 3);
        case AccountSetting.password:
          expect(body['old_password'], 'sandi-lama');
          expect(body['new_password1'], 'TestBaru34!');
          expect(body['new_password2'], 'TestBaru34!');
      }
    });
  }

  for (final newToken in [null, 'token-baru']) {
    testWidgets('ganti kata sandi, token balasan: $newToken', (tester) async {
      final requests = <http.Request>[];
      await pumpSetting(tester, AccountSetting.password, (request) async {
        requests.add(request);
        if (request.method == 'GET') return json(profileWith(version: 4));
        return json({'status': true, 'token': ?newToken});
      });
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('takarkuy.auth.token', 'test-token');
      for (final (key, value) in [
        ('old_password', 'sandi-lama'),
        ('new_password1', 'TestBaru34!'),
        ('new_password2', 'TestBaru34!'),
      ]) {
        await tester.enterText(find.byKey(ValueKey('account-$key')), value);
      }
      await tapText(tester, 'Simpan Kata Sandi');

      final expected = newToken ?? 'test-token';
      expect(requests.last.url.path, '/api/auth/profile/');
      expect(requests.last.headers['authorization'], 'Token $expected');
      expect(preferences.getString('takarkuy.auth.token'), expected);
    });
  }

  testWidgets(
    '409: Muat ulang profil memanggil loadProfile dan menyegarkan form',
    (tester) async {
      final requests = <http.Request>[];
      var conflict = true;
      await pumpSetting(tester, AccountSetting.preferences, (request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return json(profileWith(version: 4, targets: ['rendah_kalori']));
        }
        if (conflict) {
          conflict = false;
          return json({
            'error': 'Profilmu baru saja diubah dari perangkat lain. Muat ulang sebelum menyimpan.',
          }, 409);
        }
        return json(profileWith(version: 5));
      });
      await tapText(tester, 'Makan Siang');
      await tapText(tester, 'Simpan');
      expect(
        find.text(
          'Profilmu baru saja diubah dari perangkat lain. Muat ulang sebelum menyimpan.',
        ),
        findsOneWidget,
      );

      await tapText(tester, 'Muat Ulang Profil');
      expect(requests.last.method, 'GET');
      expect(requests.last.url.path, '/api/auth/profile/');
      // Halaman tetap terbuka, form memakai profil terbaru dan perubahan lama dibuang.
      expect(find.byType(AccountSettingsPage), findsOneWidget);
      expect(find.text('Muat Ulang Profil'), findsNothing);
      expect(find.textContaining('perubahan'), findsNothing);
      expect(find.textContaining('Rendah Kalori -'), findsOneWidget);

      await tapText(tester, 'Makan Malam');
      await tapText(tester, 'Simpan');
      final post = requests.lastWhere((request) => request.method != 'GET');
      final body = jsonDecode(post.body) as Map<String, dynamic>;
      expect(body['version'], 4);
      expect(body['targets'], ['rendah_kalori']);
      expect(body['meal_types'], ['sarapan', 'makan_malam']);
    },
  );

  testWidgets('409 di Ubah Profil juga memuat ulang tanpa menutup halaman', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await pumpSetting(tester, AccountSetting.account, (request) async {
      requests.add(request);
      if (request.method == 'GET') {
        return json({...profileWith(version: 7), 'full_name': 'Nama Baru'});
      }
      return json({'error': 'Profilmu baru saja diubah dari perangkat lain.'}, 409);
    });
    await tapText(tester, 'Simpan Profil');
    await tapText(tester, 'Muat Ulang Profil');
    expect(find.byType(AccountSettingsPage), findsOneWidget);
    expect(inField('full_name', 'Nama Baru'), findsOneWidget);
    await tapText(tester, 'Simpan Profil');
    final post = requests.lastWhere((request) => request.method != 'GET');
    expect(jsonDecode(post.body)['version'], 7);
  });

  testWidgets('error.fields tampil di kolom profil yang tepat', (tester) async {
    var sent = 0;
    await pumpSetting(
      tester,
      AccountSetting.account,
      (request) async {
        if (request.method != 'GET') sent++;
        return json({
          'error': 'Username sudah dipakai.',
          'fields': {
            'username': [
              {'message': 'Username sudah dipakai.', 'code': 'unique'},
            ],
          },
        }, 400);
      },
    );
    await tapText(tester, 'Simpan Profil');
    expect(inField('username', 'Username sudah dipakai.'), findsOneWidget);
    expect(find.text('Username sudah dipakai.'), findsOneWidget);
    // Simpan lagi harus terkirim ke server, bukan tertahan oleh pesan lama.
    final before = sent;
    await tapText(tester, 'Simpan Profil');
    expect(sent, before + 1);
    // Kolom yang diperbaiki langsung membersihkan pesannya.
    await tester.enterText(
      find.byKey(const ValueKey('account-username')),
      'penakar_baru',
    );
    await tester.pumpAndSettle();
    expect(find.text('Username sudah dipakai.'), findsNothing);
  });

  testWidgets('error.fields tampil di kolom kata sandi yang tepat', (
    tester,
  ) async {
    await pumpSetting(
      tester,
      AccountSetting.password,
      (_) async => json({
        'error': 'Kata sandi lama salah.',
        'fields': {
          'old_password': [
            {'message': 'Kata sandi lama salah.', 'code': 'password_incorrect'},
          ],
        },
      }, 400),
    );
    for (final (key, value) in [
      ('old_password', 'salah'),
      ('new_password1', 'TestBaru34!'),
      ('new_password2', 'TestBaru34!'),
    ]) {
      await tester.enterText(find.byKey(ValueKey('account-$key')), value);
    }
    await tapText(tester, 'Simpan Kata Sandi');
    expect(inField('old_password', 'Kata sandi lama salah.'), findsOneWidget);
  });

  testWidgets('error.fields tampil di bagian preferensi yang tepat', (
    tester,
  ) async {
    await pumpSetting(
      tester,
      AccountSetting.preferences,
      (_) async => json({
        'error': 'Pilih maksimal 10 bahan.',
        'fields': {
          'avoided_ingredients': [
            {'message': 'Pilih maksimal 10 bahan.', 'code': 'invalid'},
          ],
        },
      }, 400),
    );
    await tapText(tester, 'Makan Siang');
    await tapText(tester, 'Simpan');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('section-avoided_ingredients')),
        matching: find.text('Pilih maksimal 10 bahan.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('target gizi dan waktu makan tidak bisa dikosongkan', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await pumpSetting(tester, AccountSetting.preferences, (request) async {
      requests.add(request);
      return json(profileWith());
    });
    await tapText(tester, 'Seimbang');
    expect(find.text('Pilih minimal satu target gizi.'), findsOneWidget);
    await tapText(tester, 'Sarapan');
    expect(find.text('Pilih minimal satu waktu makan.'), findsOneWidget);
    // Pilihan terakhir tetap aktif sehingga tidak ada perubahan untuk disimpan.
    expect(find.textContaining('perubahan'), findsNothing);
    expect(find.textContaining('Seimbang -'), findsOneWidget);
    expect(requests, isEmpty);
  });

  testWidgets('bahan dihindari dicari dari ingredient_choices lalu ditambah', (
    tester,
  ) async {
    http.Request? sent;
    await pumpSetting(
      tester,
      AccountSetting.preferences,
      (request) async {
        if (request.method != 'GET') sent = request;
        return json(profileWith());
      },
      profile: profileWith(
        avoided: const [],
        choices: const [
          {'ingredient_code': 'TEMPE', 'name': 'Tempe'},
          {'ingredient_code': 'TELUR_AYAM', 'name': 'Telur Ayam'},
          {'ingredient_code': 'BAYAM', 'name': 'Bayam'},
        ],
      ),
    );
    final search = find.byKey(const ValueKey('avoided-search'));
    await tester.ensureVisible(search);
    await tester.enterText(search, 'te');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Tempe'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Telur Ayam'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Bayam'), findsNothing);
    await tester.ensureVisible(find.widgetWithText(ListTile, 'Telur Ayam'));
    await tester.tap(find.widgetWithText(ListTile, 'Telur Ayam'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Telur Ayam'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
    await tapText(tester, 'Simpan');
    expect(jsonDecode(sent!.body)['avoided_ingredients'], ['TELUR_AYAM']);
  });

  testWidgets('tanpa ingredient_choices, pencarian bahan diganti info', (
    tester,
  ) async {
    await pumpSetting(
      tester,
      AccountSetting.preferences,
      (_) async => json({}),
      profile: profileWith(choices: const []),
    );
    expect(find.text('Daftar bahan belum bisa dimuat.'), findsOneWidget);
    expect(find.byKey(const ValueKey('avoided-search')), findsNothing);
  });

  testWidgets('bar perubahan meluncur masuk lalu keluar dari pohon', (
    tester,
  ) async {
    await pumpSetting(
      tester,
      AccountSetting.preferences,
      (request) async => json(profileWith()),
    );
    final slide = find.byType(AnimatedSlide);
    expect(slide, findsNothing);

    await tester.ensureVisible(find.text('Makan Siang'));
    await tester.tap(find.text('Makan Siang'));
    await tester.pump();
    // Frame pertama: terpasang tersembunyi di bawah, belum bisa diketuk.
    expect(tester.widget<AnimatedSlide>(slide).offset, const Offset(0, 1));
    await tester.pump();
    expect(tester.widget<AnimatedSlide>(slide).offset, Offset.zero);
    await tester.pumpAndSettle();
    expect(find.text('1 perubahan'), findsOneWidget);
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.ancestor(
              of: find.text('1 perubahan'),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity,
      1,
    );

    await tester.tap(find.text('Batal'));
    await tester.pump();
    // Selama meluncur keluar isi lama tetap tampil tetapi tidak bisa diketuk.
    expect(tester.widget<AnimatedSlide>(slide).offset, const Offset(0, 1));
    expect(find.text('1 perubahan'), findsOneWidget);
    expect(
      tester
          .widgetList<IgnorePointer>(
            find.ancestor(of: slide, matching: find.byType(IgnorePointer)),
          )
          .first
          .ignoring,
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(slide, findsNothing);
    expect(find.textContaining('perubahan'), findsNothing);
  });
}
