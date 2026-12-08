import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/widgets/left_drawer.dart';
import 'package:takarkuy_apk/features/dashboard/screens/dashboard_screen.dart';
import 'package:takarkuy_apk/main.dart';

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

  Future<void> openStandaloneDrawer(
    WidgetTester tester,
    List<String> visited,
  ) async {
    final router = GoRouter(
      initialLocation: '/drawer-host',
      routes: [
        GoRoute(
          path: '/drawer-host',
          builder: (_, _) => Scaffold(
            appBar: AppBar(title: const Text('Host')),
            drawer: const LeftDrawer(),
            body: const SizedBox.shrink(),
          ),
        ),
        for (final path in [
          AppRoutes.home,
          AppRoutes.planner,
          AppRoutes.pantry,
          AppRoutes.resep,
          AppRoutes.account,
          AppRoutes.dashboard,
        ])
          GoRoute(
            path: path,
            builder: (_, _) {
              visited.add(path);
              return Scaffold(body: Text('DEST:$path'));
            },
          ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
  }

  final destinations = <(String, String, int)>[
    ('Planner', AppRoutes.planner, 0),
    ('Pantry', AppRoutes.pantry, 0),
    ('Akun', AppRoutes.account, 0),
    ('Home', AppRoutes.home, 0),
    ('Home', AppRoutes.dashboard, 1),
  ];

  for (final (label, route, index) in destinations) {
    testWidgets('drawer "$label" menavigasi ke $route', (
      tester,
    ) async {
      final visited = <String>[];
      await openStandaloneDrawer(tester, visited);
      await tester.tap(find.text(label).at(index));
      await tester.pumpAndSettle();

      expect(find.text('DEST:$route'), findsOneWidget);
      expect(visited.last, route);
    });
  }

  testWidgets('tab Buku Resep tidak lagi menampilkan hamburger drawer', (
    tester,
  ) async {
    await tester.pumpWidget(const TakarKuyApp(initialToken: 'test-token'));
    await tester.pumpAndSettle();
    GoRouter.of(
      tester.element(find.byType(DashboardScreen)),
    ).go(AppRoutes.resep);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Open navigation menu'), findsNothing);
    expect(find.byType(LeftDrawer), findsNothing);
  });
}
