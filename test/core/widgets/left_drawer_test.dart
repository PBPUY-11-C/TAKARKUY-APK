import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/features/akun/screens/profile_page.dart';

import 'package:takarkuy_apk/features/akun/screens/akun_page.dart';
import 'package:takarkuy_apk/features/dashboard/screens/dashboard_screen.dart';
import 'package:takarkuy_apk/main.dart';
import 'package:takarkuy_apk/features/pantry/pantry_page.dart';
import 'package:takarkuy_apk/features/planner/planner_page.dart';
import 'package:takarkuy_apk/features/recipe_book/screens/recipe_list_page.dart';
import 'package:takarkuy_apk/app/menu_page.dart';

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1080, 2400);
    view.devicePixelRatio = 3;
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.reset();
  });

  // Pengguna login mendarat di Dashboard; drawer tersedia di tab Resep.
  Future<void> openDrawerFromRecipes(WidgetTester tester) async {
    await tester.pumpWidget(const TakarKuyApp(initialToken: 'test-token'));
    await tester.pumpAndSettle();
    GoRouter.of(
      tester.element(find.byType(DashboardScreen)),
    ).go(AppRoutes.resep);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
  }

  final destinations = <String, Type>{
    'Smart Meal Planner': PlannerPage,
    'Smart Pantry': PantryPage,
    'Akun & Preferensi': AccountProfilePage,
    'Dashboard & Market': DashboardScreen,
  };

  for (final entry in destinations.entries) {
    testWidgets('drawer "${entry.key}" membuka halamannya', (tester) async {
      await openDrawerFromRecipes(tester);
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();

      expect(find.byType(entry.value), findsOneWidget);
      expect(find.byType(RecipeListPage), findsNothing);
    });
  }

  testWidgets('drawer tamu di halaman awal mengarah ke login', (tester) async {
    await tester.pumpWidget(const TakarKuyApp());
    await tester.tap(find.byTooltip('Buka menu navigasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Akun & Preferensi'));
    await tester.pumpAndSettle();

    expect(find.byType(AkunPage), findsOneWidget);
  });

  testWidgets('drawer "Halaman Utama" membawa pengguna login ke Dashboard', (
    tester,
  ) async {
    await openDrawerFromRecipes(tester);
    await tester.tap(find.text('Halaman Utama'));
    await tester.pumpAndSettle();

    expect(find.byType(MenuPage), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
  });
}
