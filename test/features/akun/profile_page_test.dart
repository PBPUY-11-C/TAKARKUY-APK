import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/widgets/brand_avatar.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';
import 'package:takarkuy_apk/features/akun/screens/account_settings_page.dart';
import 'package:takarkuy_apk/features/akun/screens/profile_page.dart';
import 'package:takarkuy_apk/features/akun/screens/settings_page.dart';

const profile = {
  'username': 'attarrais',
  'full_name': 'Attar Rais',
  'email': 'attar@example.com',
  'avatar': 'chef',
  'version': 3,
  'preferences': {
    'targets': ['seimbang'],
    'meal_types': ['sarapan', 'makan_siang', 'makan_malam'],
    'servings': 2,
    'allergens': ['telur', 'susu'],
    'avoided_ingredients': [
      {'code': 'JEROAN', 'name': 'Jeroan'},
    ],
    'halal_only': true,
  },
  'ingredient_choices': [
    {'ingredient_code': 'JEROAN', 'name': 'Jeroan'},
  ],
};

/// Halaman Akun dengan AuthState nyata; [requests] mencatat setiap path yang dipanggil.
Future<void> pumpProfile(
  WidgetTester tester,
  List<String> requests, {
  bool Function()? failing,
}) async {
  SharedPreferences.setMockInitialValues({});
  final api = ApiClient(
    baseUrl: 'http://localhost:8000',
    client: MockClient((request) async {
      requests.add(request.url.path);
      if (failing?.call() ?? false) return http.Response('{}', 500);
      return http.Response(jsonEncode(profile), 200);
    }),
  );
  addTearDown(api.close);
  final auth = AuthState(api, token: 'token-123', username: 'attarrais');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider.value(value: api),
        ChangeNotifierProvider.value(value: auth),
      ],
      child: MaterialApp(
        home: const AccountProfilePage(),
        routes: {
          AppRoutes.myRecipes: (_) => const Text('halaman resep saya'),
          AppRoutes.markets: (_) => const Text('halaman pasar'),
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1080, 2400);
    view.devicePixelRatio = 3;
  });
  tearDown(
    () => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first
        .reset(),
  );

  testWidgets('ringkasan profil: avatar, badge, identitas, dan 3 statistik', (
    tester,
  ) async {
    final requests = <String>[];
    await pumpProfile(tester, requests);

    expect(requests, ['/api/auth/profile/']);
    expect(find.text('Akun'), findsOneWidget);
    final avatar = tester.widget<BrandAvatar>(find.byType(BrandAvatar));
    expect(avatar.avatarKey, 'chef');
    expect(find.bySemanticsLabel('Ubah avatar profil'), findsOneWidget);
    expect(find.text('Attar Rais'), findsOneWidget);
    expect(find.text('@attarrais'), findsOneWidget);
    expect(find.textContaining('attar@example.com'), findsNothing);
    for (final (value, label) in [
      ('2', 'Porsi'),
      ('3', 'Waktu Makan'),
      ('2', 'Alergi'),
    ]) {
      expect(
        find.bySemanticsLabel('$value $label'),
        findsOneWidget,
        reason: 'statistik $label',
      );
    }
  });

  testWidgets('kartu preferensi menampilkan pill tag tiap kelompok', (
    tester,
  ) async {
    await pumpProfile(tester, []);
    expect(find.text('PREFERENSI MAKANANMU'), findsOneWidget);
    for (final text in [
      'Target Gizi',
      'Seimbang',
      'Sarapan',
      'Makan Siang',
      'Makan Malam',
      'Telur',
      'Susu',
      'Jeroan',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Alergi & Hindari'), findsNothing);
    // Label baris kartu + label statistik.
    expect(find.text('Waktu Makan'), findsNWidgets(2));
    expect(find.text('Alergi'), findsNWidgets(2));
  });

  testWidgets('Dapur & Lokasi membuka Resep Saya dan Pasar Terdekat', (
    tester,
  ) async {
    await pumpProfile(tester, []);
    expect(find.text('DAPUR & LOKASI'), findsOneWidget);
    await tester.ensureVisible(find.text('Resepku'));
    await tester.tap(find.text('Resepku'));
    await tester.pumpAndSettle();
    expect(find.text('halaman resep saya'), findsOneWidget);
    Navigator.of(tester.element(find.text('halaman resep saya'))).pop();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pasar Terdekat'));
    await tester.tap(find.text('Pasar Terdekat'));
    await tester.pumpAndSettle();
    expect(find.text('halaman pasar'), findsOneWidget);
  });

  testWidgets('Keluar meminta konfirmasi dan Batal tidak mengeluarkan akun', (
    tester,
  ) async {
    final requests = <String>[];
    await pumpProfile(tester, requests);
    final logout = find.text('Keluar');
    await tester.ensureVisible(logout);
    await tester.tap(logout);
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari akun?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari akun?'), findsNothing);
    expect(requests, isNot(contains('/api/auth/logout/')));
  });

  testWidgets('ikon gear membuka Pengaturan dengan tiga menu akun', (
    tester,
  ) async {
    await pumpProfile(tester, []);
    final gear = find.byTooltip('Pengaturan');
    final gearButton = find.ancestor(
      of: gear,
      matching: find.byType(IconButton),
    );
    expect(tester.getSize(gearButton).width, greaterThanOrEqualTo(48));
    await tester.tap(gear);
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.text('Sesuaikan tampilan dan preferensi dapurmu.'), findsOne);
    expect(find.text('Edit Profil'), findsOneWidget);
    expect(find.text('Nama, username, email & avatar'), findsOneWidget);
    expect(find.text('Preferensi Makanan & Alergi'), findsOneWidget);
    expect(find.text('Seimbang - 2 orang - 2 alergi'), findsOneWidget);
    expect(find.text('Ganti Kata Sandi'), findsOneWidget);
    expect(find.byTooltip('Kembali'), findsOneWidget);

    await tester.tap(find.text('Ganti Kata Sandi'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<AccountSettingsPage>(find.byType(AccountSettingsPage))
          .setting,
      AccountSetting.password,
    );
  });

  testWidgets('tidak ada jejak Hapus Akun di profil maupun pengaturan', (
    tester,
  ) async {
    final requests = <String>[];
    await pumpProfile(tester, requests);
    expect(find.textContaining('Hapus'), findsNothing);
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hapus Akun'), findsNothing);
    for (final menu in [
      'Edit Profil',
      'Preferensi Makanan & Alergi',
      'Ganti Kata Sandi',
    ]) {
      await tester.tap(find.text(menu));
      await tester.pumpAndSettle();
      expect(find.textContaining('Hapus Akun'), findsNothing, reason: menu);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
    }
    expect(requests.where((path) => path.contains('delete')), isEmpty);
  });

  testWidgets('muat ulang gagal: profil dan tombol Keluar tetap ada', (tester) async {
    var fail = false;
    await pumpProfile(tester, [], failing: () => fail);
    fail = true;
    final context = tester.element(find.byType(AccountProfilePage));
    await tester.runAsync(context.read<AuthState>().loadProfile);
    await tester.pumpAndSettle();
    expect(find.text('Attar Rais'), findsWidgets);
    expect(find.text('Coba lagi'), findsNothing);
  });
}
