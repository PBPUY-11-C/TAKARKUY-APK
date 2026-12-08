import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/features/dashboard/data/dashboard_models.dart';
import 'package:takarkuy_apk/features/dashboard/screens/dashboard_screen.dart';

Widget _routedDashboard(
  DashboardRepository repo,
  List<String> visited,
) {
  final router = GoRouter(
    initialLocation: AppRoutes.dashboard,
    routes: [
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (_, _) => DashboardScreen(repository: repo),
      ),
      for (final path in [
        AppRoutes.plannerNew,
        AppRoutes.pantryScan,
        AppRoutes.myRecipes,
        AppRoutes.markets,
        AppRoutes.pantry,
        AppRoutes.resep,
      ])
        GoRoute(
          path: path,
          builder: (_, _) {
            visited.add(path);
            return Scaffold(body: Text('ROUTE:$path'));
          },
        ),
    ],
  );
  return MaterialApp.router(routerConfig: router);
}

DashboardRepository _emptyRepo() {
  final client = MockClient((request) async {
    if (request.url.path == '/api/dashboard/summary/') {
      return http.Response(
        jsonEncode({
          'today': '2026-12-06',
          'plans': const [],
          'week': const [],
          'week_has_meals': false,
          'unsaved_draft': null,
          'stock_counts': {'total': 0, 'soon': 0, 'unknown': 0, 'expired': 0},
          'stock_groups': {'soon': const [], 'unknown': const [], 'expired': const []},
          'cooking_count': 0,
          'recent_cooking': const [],
          'my_recipe_count': 0,
        }),
        200,
      );
    }
    return http.Response(jsonEncode({'recipes': const [], 'servings': 2}), 200);
  });
  return DashboardRepository(ApiClient(client: client, baseUrl: 'https://api.test'));
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1170, 2532);
    view.devicePixelRatio = 3;
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.reset();
  });

  testWidgets('quick action Buat Plan membuka AppRoutes.plannerNew via go_router', (
    tester,
  ) async {
    final visited = <String>[];
    await tester.pumpWidget(_routedDashboard(_emptyRepo(), visited));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buat Rencana'));
    await tester.pumpAndSettle();

    expect(find.text('ROUTE:${AppRoutes.plannerNew}'), findsOneWidget);
  });

  testWidgets('quick action Pindai Struk membuka AppRoutes.pantryScan via go_router', (
    tester,
  ) async {
    final visited = <String>[];
    await tester.pumpWidget(_routedDashboard(_emptyRepo(), visited));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pindai Struk'));
    await tester.pumpAndSettle();

    expect(find.text('ROUTE:${AppRoutes.pantryScan}'), findsOneWidget);
  });

  testWidgets('quick action Pasar membuka AppRoutes.markets via go_router', (
    tester,
  ) async {
    final visited = <String>[];
    await tester.pumpWidget(_routedDashboard(_emptyRepo(), visited));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pasar'));
    await tester.pumpAndSettle();

    expect(find.text('ROUTE:${AppRoutes.markets}'), findsOneWidget);
  });

  testWidgets('tautan Pantry membuka AppRoutes.pantry via go_router', (
    tester,
  ) async {
    final visited = <String>[];
    final client = MockClient((request) async {
      if (request.url.path == '/api/dashboard/summary/') {
        return http.Response(
          jsonEncode({
            'today': '2026-12-06',
            'plans': const [],
            'week': const [],
            'week_has_meals': false,
            'unsaved_draft': null,
            'stock_counts': {'total': 1, 'soon': 1, 'unknown': 0, 'expired': 0},
            'stock_groups': {
              'soon': [
                {
                  'id': 's1',
                  'name': 'Bayam',
                  'quantity': 1,
                  'unit': 'ikat',
                  'expiry_status': 'soon',
                  'expires_on': '2026-12-07',
                },
              ],
              'unknown': const [],
              'expired': const [],
            },
            'cooking_count': 0,
            'recent_cooking': const [],
            'my_recipe_count': 0,
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'recipes': const [], 'servings': 2}), 200);
    });
    final repo = DashboardRepository(
      ApiClient(client: client, baseUrl: 'https://api.test'),
    );
    await tester.pumpWidget(_routedDashboard(repo, visited));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pantry'));
    await tester.pumpAndSettle();

    expect(find.text('ROUTE:${AppRoutes.pantry}'), findsOneWidget);
  });
}
