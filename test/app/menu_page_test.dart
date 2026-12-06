import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:takarkuy_apk/app/menu_page.dart';
import 'package:takarkuy_apk/features/akun/screens/akun_page.dart';
import 'package:takarkuy_apk/features/dashboard/screens/dashboard_screen.dart';
import 'package:takarkuy_apk/main.dart';

void main() {
  // Ukuran layar HP umum (360 x 800).
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1080, 2400);
    view.devicePixelRatio = 3;
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.reset();
  });

  testWidgets('landing tamu: logo, headline, satu ajakan, tanpa kartu modul', (
    tester,
  ) async {
    await tester.pumpWidget(const TakarKuyApp());
    await tester.pumpAndSettle();

    expect(find.byType(MenuPage), findsOneWidget);
    expect(find.text(MenuPage.headline), findsOneWidget);
    expect(find.text('TATA KELOLA ANGGARAN & RESEP'), findsOneWidget);
    expect(find.bySemanticsLabel('TAKARKUY'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Mulai Sekarang →'), findsOneWidget);
    expect(find.byType(SvgPicture), findsWidgets);
    for (final old in ['Planner', 'Pantry', 'Dashboard', 'Akun']) {
      expect(find.text(old), findsNothing);
    }
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('"Mulai Sekarang" membuka halaman login', (tester) async {
    await tester.pumpWidget(const TakarKuyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai Sekarang →'));
    await tester.pumpAndSettle();

    expect(find.byType(AkunPage), findsOneWidget);
  });

  testWidgets('layar pendek tetap bisa digulir tanpa overflow', (tester) async {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(960, 1500); // 320 x 500
    await tester.pumpWidget(const TakarKuyApp());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Mulai Sekarang →'), 100);
    expect(find.text('Mulai Sekarang →'), findsOneWidget);
  });

  testWidgets('kurangi gerakan: konten langsung tampil tanpa animasi', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: MenuPage()),
      ),
    );
    await tester.pump();

    final fades = tester.widgetList<FadeTransition>(
      find.ancestor(
        of: find.text(MenuPage.headline),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fades.first.opacity.value, 1);
  });

  testWidgets('pengguna login langsung mendarat di Dashboard', (tester) async {
    await tester.pumpWidget(const TakarKuyApp(initialToken: 'test-token'));
    await tester.pumpAndSettle();

    expect(find.byType(MenuPage), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
  });
}
