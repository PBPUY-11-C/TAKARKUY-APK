import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/app/menu_page.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/widgets/floating_pill_nav_bar.dart';
import 'package:takarkuy_apk/features/akun/screens/akun_page.dart';
import 'package:takarkuy_apk/features/akun/screens/profile_page.dart';
import 'package:takarkuy_apk/features/akun/screens/signup_page.dart';
import 'package:takarkuy_apk/features/dashboard/screens/dashboard_screen.dart';
import 'package:takarkuy_apk/features/dashboard/screens/my_recipes_page.dart';
import 'package:takarkuy_apk/features/pantry/pantry_page.dart';
import 'package:takarkuy_apk/features/pantry/screens/input_manual.dart';
import 'package:takarkuy_apk/features/pantry/screens/scan_receipt.dart';
import 'package:takarkuy_apk/features/planner/planner_page.dart';
import 'package:takarkuy_apk/features/planner/screens/create_plan_page.dart';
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

  GoRouter routerOf(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first));

  Future<void> openAs(WidgetTester tester, String path, {String? token}) async {
    await tester.pumpWidget(TakarKuyApp(initialToken: token));
    await tester.pumpAndSettle();
    routerOf(tester).go(path);
    await tester.pumpAndSettle();
  }

  final tabs = <String, Type>{
    AppRoutes.dashboard: DashboardScreen,
    AppRoutes.planner: PlannerPage,
    AppRoutes.pantry: PantryPage,
    AppRoutes.resep: RecipeListPage,
    AppRoutes.account: AccountProfilePage,
  };

  tabs.entries.toList().asMap().forEach((index, entry) {
    testWidgets('tab ${entry.key} membuka ${entry.value} dengan dock aktif', (
      tester,
    ) async {
      await openAs(tester, entry.key, token: 'test-token');

      expect(find.byType(entry.value), findsOneWidget);
      final dock = tester.widget<FloatingPillNavBar>(
        find.byType(FloatingPillNavBar),
      );
      expect(dock.currentIndex, index);
    });
  });

  final subFlows = <String, Type>{
    AppRoutes.plannerNew: CreatePlanPage,
    AppRoutes.pantryScan: ScanReceiptPage,
    AppRoutes.pantryManual: InputManualPage,
    AppRoutes.myRecipes: MyRecipesPage,
    AppRoutes.markets: MarketLocatorPage,
  };

  for (final entry in subFlows.entries) {
    testWidgets('sub-alur ${entry.key} tampil layar penuh tanpa dock', (
      tester,
    ) async {
      await openAs(tester, entry.key, token: 'test-token');

      expect(find.byType(entry.value), findsOneWidget);
      expect(find.byType(FloatingPillNavBar), findsNothing);
    });
  }

  final guestPages = <String, Type>{
    AppRoutes.home: MenuPage,
    AppRoutes.login: AkunPage,
    AppRoutes.signup: SignupPage,
  };

  for (final entry in guestPages.entries) {
    testWidgets('tamu membuka ${entry.key} sebagai ${entry.value}', (
      tester,
    ) async {
      await openAs(tester, entry.key);

      expect(find.byType(entry.value), findsOneWidget);
      expect(find.byType(FloatingPillNavBar), findsNothing);
    });

    testWidgets('pengguna login di ${entry.key} dialihkan ke Dashboard', (
      tester,
    ) async {
      await openAs(tester, entry.key, token: 'test-token');

      expect(find.byType(entry.value), findsNothing);
      expect(find.byType(DashboardScreen), findsOneWidget);
    });
  }

  for (final path in [
    AppRoutes.planner,
    AppRoutes.pantryScan,
    AppRoutes.markets,
    AppRoutes.resepDetail('RCP-01'),
  ]) {
    testWidgets('rute dilindungi $path mengarahkan tamu ke login', (
      tester,
    ) async {
      await openAs(tester, path);

      expect(find.byType(AkunPage), findsOneWidget);
    });
  }

  testWidgets('ketuk dock berpindah tab', (tester) async {
    await tester.pumpWidget(const TakarKuyApp(initialToken: 'test-token'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(FloatingPillNavBar),
        matching: find.text('Pantry'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PantryPage), findsOneWidget);
    expect(
      tester.widget<FloatingPillNavBar>(find.byType(FloatingPillNavBar))
          .currentIndex,
      2,
    );
  });

  testWidgets('sub-alur memakai transisi bersama dan kembali ke tabnya', (
    tester,
  ) async {
    await openAs(tester, AppRoutes.planner, token: 'test-token');
    routerOf(tester).push(AppRoutes.plannerNew);
    await tester.pumpAndSettle();

    final route = ModalRoute.of(tester.element(find.byType(CreatePlanPage)))!;
    expect(route.transitionDuration, AppRoutes.transitionDuration);

    GoRouter.of(tester.element(find.byType(CreatePlanPage))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(CreatePlanPage), findsNothing);
    expect(find.byType(PlannerPage), findsOneWidget);
    expect(find.byType(FloatingPillNavBar), findsOneWidget);
  });

  testWidgets('halaman akun memuat profil lewat token dan menyediakan logout', (
    tester,
  ) async {
    var logoutRequests = 0;
    final client = MockClient((request) async {
      expect(request.headers['authorization'], 'Token token-123');
      // Pengguna login mendarat di Dashboard dulu, yang memuat Resep Saya.
      if (request.url.path == '/api/dashboard/recipes/') {
        return http.Response('[]', 200);
      }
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
    await tester.pumpAndSettle();
    routerOf(tester).go(AppRoutes.account);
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
