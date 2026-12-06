import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:go_router/go_router.dart';

import 'package:takarkuy_apk/app/menu_page.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';
import 'package:takarkuy_apk/core/theme/app_appearance.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/theme/app_palette.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/main.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => AppColors.usePalette(AppPalette.light));

  test('pengaturan tampilan tersimpan dan dimuat ulang', () async {
    final controller = AppAppearanceController();
    var notified = 0;
    controller.addListener(() => notified++);

    await controller.setDark(true);
    await controller.setTextSize(AppTextSize.besar);
    expect(controller.themeMode, ThemeMode.dark);
    expect(notified, 2);

    final reloaded = AppAppearanceController();
    await reloaded.load();
    expect(reloaded.isDark, isTrue);
    expect(reloaded.textSize, AppTextSize.besar);
  });

  test('nilai tersimpan yang tidak dikenal kembali ke Normal', () async {
    SharedPreferences.setMockInitialValues({
      AppAppearanceController.textSizeKey: 'raksasa',
    });
    final controller = AppAppearanceController();
    await controller.load();
    expect(controller.textSize, AppTextSize.normal);
    expect(controller.isDark, isFalse);
  });

  for (final palette in [AppPalette.light, AppPalette.dark]) {
    test('pasangan warna ${palette.brightness.name} lolos WCAG AA', () {
      final pairs = {
        'ink/surface': (palette.ink, palette.surface),
        'ink/canvas': (palette.ink, palette.canvas),
        'muted/surface': (palette.muted, palette.surface),
        'muted/canvas': (palette.muted, palette.canvas),
        'green/surface': (palette.green, palette.surface),
        'surface/green (teks tombol)': (palette.surface, palette.green),
        'green/lime': (palette.green, palette.lime),
        'ink/lime': (palette.ink, palette.lime),
        'green/soft': (palette.green, palette.soft),
        'green/sageSoft': (palette.green, palette.sageSoft),
        'warn/warnSoft': (palette.warn, palette.warnSoft),
        'danger/dangerSoft': (palette.danger, palette.dangerSoft),
        'unknown/unknownSoft': (palette.unknown, palette.unknownSoft),
      };
      for (final MapEntry(key: name, value: (fg, bg)) in pairs.entries) {
        expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: name);
      }
    });
  }

  test('tema gelap memakai palet gelap', () {
    expect(AppTheme.dark.brightness, Brightness.dark);
    expect(AppTheme.dark.scaffoldBackgroundColor, AppPalette.dark.canvas);
    expect(AppTheme.dark.colorScheme.primary, AppPalette.dark.green);
    expect(AppTheme.light.colorScheme.primary, AppPalette.light.green);
  });

  testWidgets('aplikasi mengikuti Mode Gelap dan ukuran teks yang tersimpan', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      AppAppearanceController.darkKey: true,
      AppAppearanceController.textSizeKey: 'ekstraBesar',
    });
    await tester.pumpWidget(const TakarKuyApp());
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(MenuPage));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(AppColors.palette, AppPalette.dark);
    expect(MediaQuery.textScalerOf(context).scale(10), closeTo(13, 0.001));

    await context.read<AppAppearanceController>().setDark(false);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(MenuPage))).brightness,
      Brightness.light,
    );
    expect(AppColors.palette, AppPalette.light);
  });

  for (final (name, stored) in [
    ('Mode Gelap', <String, Object>{AppAppearanceController.darkKey: true}),
    (
      'Teks Ekstra Besar',
      <String, Object>{AppAppearanceController.textSizeKey: 'ekstraBesar'},
    ),
  ]) {
    testWidgets('$name: semua tab utama dan sub-alur tampil tanpa error', (
      tester,
    ) async {
      final view = tester.view;
      view.physicalSize = const Size(1236, 2745); // 412 x 915 dp, emulator demo
      view.devicePixelRatio = 3;
      addTearDown(view.reset);
      SharedPreferences.setMockInitialValues(stored);
      await tester.pumpWidget(const TakarKuyApp(initialToken: 'test-token'));
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      for (final path in [
        AppRoutes.dashboard,
        AppRoutes.planner,
        AppRoutes.pantry,
        AppRoutes.resep,
        AppRoutes.account,
        AppRoutes.plannerNew,
        AppRoutes.pantryManual,
        AppRoutes.myRecipes,
        AppRoutes.markets,
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: path);
        final scaffold = tester.element(find.byType(Scaffold).last);
        final dark = stored.containsKey(AppAppearanceController.darkKey);
        expect(
          Theme.of(scaffold).brightness,
          dark ? Brightness.dark : Brightness.light,
          reason: path,
        );
      }
      if (!stored.containsKey(AppAppearanceController.darkKey)) return;
      router.go(AppRoutes.dashboard);
      await tester.pumpAndSettle();
      final cards = find.byType(TakarCard);
      if (cards.evaluate().isNotEmpty) {
        final material = tester.widget<Material>(
          find
              .descendant(of: cards.first, matching: find.byType(Material))
              .first,
        );
        expect(material.color, AppPalette.dark.surface);
      }
    });
  }
}
