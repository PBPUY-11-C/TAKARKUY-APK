import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:takarkuy_apk/app/menu_page.dart';
import 'package:takarkuy_apk/core/widgets/floating_pill_nav_bar.dart';
import 'package:takarkuy_apk/core/widgets/takar_aurora_background.dart';
import 'package:takarkuy_apk/features/akun/screens/akun_page.dart';
import 'package:takarkuy_apk/features/akun/screens/profile_page.dart';
import 'package:takarkuy_apk/features/akun/screens/signup_page.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';
import 'package:takarkuy_apk/features/dashboard/screens/dashboard_screen.dart';
import 'package:takarkuy_apk/features/dashboard/screens/my_recipes_page.dart';
import 'package:takarkuy_apk/features/pantry/pantry_page.dart';
import 'package:takarkuy_apk/features/pantry/screens/input_manual.dart';
import 'package:takarkuy_apk/features/pantry/screens/scan_receipt.dart';
import 'package:takarkuy_apk/features/planner/planner_page.dart';
import 'package:takarkuy_apk/features/planner/screens/create_plan_page.dart';
import 'package:takarkuy_apk/features/planner/screens/plan_detail_page.dart';
import 'package:takarkuy_apk/features/recipe_book/screens/recipe_detail_page.dart';
import 'package:takarkuy_apk/features/recipe_book/screens/recipe_list_page.dart';

/// Alamat setiap halaman utama; modul memakai konstanta ini, bukan menulis string sendiri.
abstract final class AppRoutes {
  static const home = '/';
  static const planner = '/planner';
  static const plannerNew = '/planner/new';
  static String plannerDetail(String id) => '/planner/plans/$id';
  static const pantry = '/pantry';
  static const pantryScan = '/pantry/scan';
  static const pantryManual = '/pantry/manual';
  static const resep = '/resep';
  static String resepDetail(String code) =>
      '/resep/${Uri.encodeComponent(code)}';
  static const dashboard = '/dashboard';
  static const myRecipes = '/dashboard/recipes';
  static const markets = '/dashboard/markets';
  static const login = '/login';
  static const signup = '/signup';
  static const account = '/account';

  static const transitionDuration = Duration(milliseconds: 260);
}

/// Membuat router aplikasi; dipanggil sekali di akar aplikasi.
GoRouter createAppRouter(AuthState authState) => GoRouter(
  refreshListenable: authState,
  redirect: (context, state) {
    final path = state.uri.path;
    const protected = {
      AppRoutes.planner,
      AppRoutes.plannerNew,
      AppRoutes.pantry,
      AppRoutes.resep,
      AppRoutes.dashboard,
      AppRoutes.account,
    };
    final isProtected =
        protected.contains(path) ||
        path.startsWith('${AppRoutes.planner}/') ||
        path.startsWith('${AppRoutes.pantry}/') ||
        path.startsWith('${AppRoutes.resep}/') ||
        path.startsWith('${AppRoutes.dashboard}/');
    if (isProtected && !authState.isAuthenticated) {
      return AppRoutes.login;
    }
    const guestOnly = {AppRoutes.home, AppRoutes.login, AppRoutes.signup};
    if (guestOnly.contains(path) && authState.isAuthenticated) {
      return AppRoutes.dashboard;
    }
    return null;
  },
  routes: [
    // Lima tab utama berbagi dock; urutan cabang = urutan tab FloatingPillNavBar.
    StatefulShellRoute(
      // Seperti indexedStack bawaan, plus HeroMode: FAB di tab yang tersembunyi tidak ikut
      // animasi Hero saat sub-alur dibuka (tag default FAB bentrok antar-tab).
      navigatorContainerBuilder: (context, shell, children) => IndexedStack(
        index: shell.currentIndex,
        children: [
          for (var i = 0; i < children.length; i++)
            Offstage(
              offstage: i != shell.currentIndex,
              child: TickerMode(
                enabled: i == shell.currentIndex,
                child: HeroMode(
                  enabled: i == shell.currentIndex,
                  child: children[i],
                ),
              ),
            ),
        ],
      ),
      builder: (context, state, shell) => TakarAuroraBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          body: shell,
          bottomNavigationBar: FloatingPillNavBar(
            currentIndex: shell.currentIndex,
            // Ketuk tab aktif lagi untuk kembali ke halaman awal tab itu.
            onTap: (index) => shell.goBranch(
              index,
              initialLocation: index == shell.currentIndex,
            ),
          ),
        ),
      ),
      branches: [
        for (final (path, page) in const [
          (AppRoutes.dashboard, DashboardScreen()),
          (AppRoutes.planner, PlannerPage()),
          (AppRoutes.pantry, PantryPage()),
          (AppRoutes.resep, RecipeListPage()),
          (AppRoutes.account, AccountProfilePage()),
        ])
          StatefulShellBranch(routes: [_route(path, page)]),
      ],
    ),
    // Sub-alur di navigator akar: layar penuh tanpa dock.
    _route(AppRoutes.home, const MenuPage()),
    _route(AppRoutes.plannerNew, const CreatePlanPage()),
    _routeWith(
      '/planner/plans/:id',
      (state) => PlanDetailPage(planId: state.pathParameters['id']!),
    ),
    _route(AppRoutes.pantryScan, const ScanReceiptPage()),
    _route(AppRoutes.pantryManual, const InputManualPage()),
    _route(AppRoutes.myRecipes, const MyRecipesPage()),
    _route(AppRoutes.markets, const MarketLocatorPage()),
    _routeWith(
      '/resep/:code',
      (state) {
        final extra = state.extra;
        final map = extra is Map ? extra : const <Object?, Object?>{};
        return RecipeDetailPage(
          recipeCode: state.pathParameters['code']!,
          mealSlotId: map['mealSlotId'] as int?,
          initialCooked: map['isCooked'] == true,
          canCook: map['canCook'] == true,
          canUndo: map['canUndo'] == true,
        );
      },
    ),
    _sheetRoute(AppRoutes.login, const AkunPage()),
    _sheetRoute(AppRoutes.signup, const SignupPage()),
  ],
);

/// Transisi lembaran naik (slide-up sheet) untuk layar Masuk/Daftar dari Landing.
GoRoute _sheetRoute(String path, Widget page) => GoRoute(
  path: path,
  pageBuilder: (context, state) => CustomTransitionPage<void>(
    key: state.pageKey,
    name: path,
    arguments: state.extra,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    child: page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: Tween<double>(begin: 0.4, end: 1).animate(curved),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.22),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  ),
);

/// Rute dengan transisi bersama: halaman baru memudar sambil sedikit naik.
GoRoute _route(String path, Widget page) => _routeWith(path, (_) => page);

/// Sama dengan `_route`, untuk halaman yang butuh parameter dari alamat (mis. `:id`).
GoRoute _routeWith(String path, Widget Function(GoRouterState state) build) => GoRoute(
  path: path,
  pageBuilder: (context, state) => CustomTransitionPage<void>(
    key: state.pageKey,
    name: path,
    // `extra` diteruskan sebagai arguments agar ModalRoute.settings.arguments tetap terbaca.
    arguments: state.extra,
    transitionDuration: AppRoutes.transitionDuration,
    reverseTransitionDuration: AppRoutes.transitionDuration,
    child: build(state),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  ),
);
