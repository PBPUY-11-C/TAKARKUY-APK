import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/app/menu_page.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/features/akun/screens/akun_page.dart';
import 'package:takarkuy_apk/features/akun/screens/profile_page.dart';
import 'package:takarkuy_apk/features/akun/screens/signup_page.dart';
import 'package:takarkuy_apk/features/dashboard/screens/dashboard_screen.dart';
import 'package:takarkuy_apk/features/pantry/pantry_page.dart';
import 'package:takarkuy_apk/features/planner/planner_page.dart';
import 'package:takarkuy_apk/features/recipe_book/screens/recipe_list_page.dart';
import 'package:takarkuy_apk/main.dart';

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

  final pages = <String, Type>{
    AppRoutes.home: MenuPage,
    AppRoutes.planner: PlannerPage,
    AppRoutes.pantry: PantryPage,
    AppRoutes.resep: RecipeListPage,
    AppRoutes.dashboard: DashboardScreen,
    AppRoutes.login: AkunPage,
    AppRoutes.signup: SignupPage,
  };

  for (final entry in pages.entries) {
    testWidgets('rute ${entry.key} membuka ${entry.value}', (tester) async {
      const protected = {
        AppRoutes.planner,
        AppRoutes.pantry,
        AppRoutes.resep,
        AppRoutes.dashboard,
      };
      await tester.pumpWidget(
        TakarKuyApp(
          initialToken: protected.contains(entry.key) ? 'test-token' : null,
        ),
      );
      final router = GoRouter.of(tester.element(find.byType(MenuPage)));
      router.go(entry.key);
      await tester.pumpAndSettle();

      expect(find.byType(entry.value), findsOneWidget);
    });
  }

  testWidgets('perpindahan halaman memakai transisi bersama', (tester) async {
    await tester.pumpWidget(const TakarKuyApp(initialToken: 'test-token'));
    GoRouter.of(tester.element(find.byType(MenuPage))).push(AppRoutes.planner);
    await tester.pumpAndSettle();

    final route = ModalRoute.of(tester.element(find.byType(PlannerPage)))!;
    expect(route.transitionDuration, AppRoutes.transitionDuration);
  });

  testWidgets('kembali dari halaman modul ke halaman awal', (tester) async {
    await tester.pumpWidget(const TakarKuyApp(initialToken: 'test-token'));
    await tester.tap(find.text('Pantry'));
    await tester.pumpAndSettle();
    expect(find.byType(PantryPage), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(MenuPage), findsOneWidget);
  });

  testWidgets('rute modul yang dilindungi mengarahkan tamu ke login', (
    tester,
  ) async {
    await tester.pumpWidget(const TakarKuyApp());
    final router = GoRouter.of(tester.element(find.byType(MenuPage)));
    router.go(AppRoutes.planner);
    await tester.pumpAndSettle();

    expect(find.byType(AkunPage), findsOneWidget);
    expect(find.byType(PlannerPage), findsNothing);
  });

  testWidgets('halaman akun memuat profil lewat token dan menyediakan logout', (
    tester,
  ) async {
    var logoutRequests = 0;
    final client = MockClient((request) async {
      expect(request.headers['authorization'], 'Token token-123');
      if (request.url.path.endsWith('/logout/')) {
        logoutRequests++;
        return http.Response('{}', 200);
      }
      return http.Response(
        jsonEncode({
          'username': 'attarrais',
          'full_name': 'Attar Rais',
          'email': 'attar@example.com',
          'avatar': 'chef',
          'preferences': {
            'targets': ['seimbang'],
            'allergens': [],
          },
        }),
        200,
      );
    });
    await tester.pumpWidget(
      TakarKuyApp(
        initialToken: 'token-123',
        initialUsername: 'attarrais',
        client: client,
      ),
    );
    GoRouter.of(tester.element(find.byType(MenuPage))).go(AppRoutes.account);
    await tester.pumpAndSettle();

    expect(find.text('@attarrais'), findsOneWidget);
    final carrot = find.widgetWithText(ChoiceChip, 'Wortel');
    await tester.ensureVisible(carrot);
    await tester.tap(carrot);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(carrot).selected, isTrue);
    final appBar = find.byType(AppBar);
    expect(
      find.descendant(of: appBar, matching: find.text('Akun')),
      findsOneWidget,
    );
    final securityTab = find.widgetWithText(TextButton, 'Keamanan');
    await tester.ensureVisible(securityTab);
    await tester.tap(securityTab);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: appBar, matching: find.text('Keamanan')),
      findsOneWidget,
    );
    expect(find.text('Ubah Kata Sandi'), findsOneWidget);
    expect(find.text('Perbarui Sandi'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Preferensi'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: appBar, matching: find.text('Preferensi')),
      findsOneWidget,
    );
    expect(find.text('Preferensi Makanan'), findsOneWidget);
    expect(find.text('Simpan Preferensi Makanan'), findsOneWidget);
    expect(find.text('Katalog bahan belum tersedia.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Keluar'), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'Akun'));
    await tester.pumpAndSettle();

    expect(find.text('Keluar'), findsOneWidget);
    await tester.ensureVisible(find.text('Keluar'));
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar akun?'), findsOneWidget);
    expect(logoutRequests, 0);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(logoutRequests, 0);
    expect(find.byType(AccountProfilePage), findsOneWidget);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(logoutRequests, 1);
    expect(find.byType(AccountProfilePage), findsNothing);
    expect(find.byType(MenuPage), findsOneWidget);
  });
}
