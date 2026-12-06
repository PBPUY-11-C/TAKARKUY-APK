import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:takarkuy_apk/app/menu_page.dart';
import 'package:takarkuy_apk/features/akun/screens/akun_page.dart';
import 'package:takarkuy_apk/features/dashboard/screens/dashboard_screen.dart';
import 'package:takarkuy_apk/main.dart';

void main() {
  // Ukuran layar HP umum (360 x 800) agar kelima kartu terlihat tanpa scroll.
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1080, 2400);
    view.devicePixelRatio = 3;
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.reset();
  });

  testWidgets('halaman awal menampilkan nama aplikasi dan kelima modul', (
    tester,
  ) async {
    await tester.pumpWidget(const TakarKuyApp());

    expect(find.text('TAKARKUY'), findsOneWidget);
    for (final name in ['Planner', 'Pantry', 'Akun', 'Resep', 'Dashboard']) {
      expect(find.text(name), findsOneWidget);
    }
  });

  for (final name in ['Planner', 'Pantry', 'Dashboard', 'Resep']) {
    testWidgets('kartu $name untuk tamu diarahkan ke login', (tester) async {
      await tester.pumpWidget(const TakarKuyApp());
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();

      expect(find.byType(AkunPage), findsOneWidget);
    });
  }

  testWidgets('pengguna login langsung mendarat di Dashboard', (tester) async {
    await tester.pumpWidget(const TakarKuyApp(initialToken: 'test-token'));
    await tester.pumpAndSettle();

    expect(find.byType(MenuPage), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('kartu Akun membuka halaman Akun', (tester) async {
    await tester.pumpWidget(const TakarKuyApp());
    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();

    expect(find.byType(AkunPage), findsOneWidget);
  });
}
