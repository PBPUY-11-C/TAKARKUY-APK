import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/theme/app_palette.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/main.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  tearDown(() => AppColors.usePalette(AppPalette.light));

  test('warna inti Kue Lapis Modern (Light & Calibrated Dark)', () {
    expect(AppPalette.light.canvas, const Color(0xFFFAFBF9));
    expect(AppPalette.light.surface, const Color(0xFFFFFFFF));
    expect(AppPalette.light.soft, const Color(0xFFEBF8F1));
    expect(AppPalette.light.sageSoft, const Color(0xFFD5F0E1));
    expect(AppPalette.light.green, const Color(0xFF007043));
    expect(AppPalette.light.greenMid, const Color(0xFF005935));
    expect(AppPalette.light.ink, const Color(0xFF0E291D));
    expect(AppPalette.light.muted, const Color(0xFF557063));
    expect(AppPalette.light.border, const Color(0xFFDCE7E0));
    expect(AppPalette.light.line, const Color(0xFFB6CBC0));
    expect(AppPalette.light.pink, const Color(0xFFFF94C6));
    expect(AppPalette.light.pinkSoft, const Color(0xFFFFF1F7));
    expect(AppPalette.light.pinkBorder, const Color(0xFFFFD8EB));
    expect(AppPalette.light.pinkText, const Color(0xFFB9266B));
    expect(AppPalette.light.yellow, const Color(0xFFFFD633));
    expect(AppPalette.light.yellowSoft, const Color(0xFFFFF8D9));
    expect(AppPalette.light.yellowInk, const Color(0xFF0E291D));
    expect(AppPalette.light.nutritionRings, hasLength(4));
    expect(AppPalette.light.nutritionRingTracks, hasLength(4));

    expect(AppPalette.dark.canvas, const Color(0xFF0E1512));
    expect(AppPalette.dark.surface, const Color(0xFF15201B));
    expect(AppPalette.dark.soft, const Color(0xFF16261F));
    expect(AppPalette.dark.sageSoft, const Color(0xFF243D32));
    expect(AppPalette.dark.green, const Color(0xFF2EC47F));
    expect(AppPalette.dark.onGreen, const Color(0xFF071D13));
    expect(AppPalette.dark.pink, const Color(0xFFFF9BC8));
    expect(AppPalette.dark.pinkSoft, const Color(0xFF221B21));
    expect(AppPalette.dark.pinkBorder, const Color(0xFF59394C));
    expect(AppPalette.dark.pinkText, const Color(0xFFFFC2DF));
    expect(AppPalette.dark.yellow, const Color(0xFFFFE054));
    expect(AppPalette.dark.heroBorder, const Color(0xFF59394C));
    expect(AppPalette.dark.heroInk, const Color(0xFFFAF4F7));
  });

  test('pasangan warna pill, hero, dan tombol lolos kontras WCAG AA di Light & Dark', () {
    for (final p in [AppPalette.light, AppPalette.dark]) {
      expect(_contrast(p.warn, p.warnSoft), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.danger, p.dangerSoft), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.unknown, p.unknownSoft), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.green, p.sageSoft), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.onGreen, p.green), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.pinkText, p.pinkSoft), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.yellowInk, p.yellow), greaterThanOrEqualTo(4.5));
      for (final bg in p.heroGradient) {
        expect(_contrast(p.heroInk, bg), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('tema terang memakai Pandan Emerald sebagai warna utama', () {
    final theme = AppTheme.light;
    expect(theme.colorScheme.primary, AppColors.green);
    expect(theme.scaffoldBackgroundColor, AppColors.canvas);
    expect(theme.appBarTheme.backgroundColor, Colors.transparent);
    expect(theme.appBarTheme.foregroundColor, AppColors.ink);
    expect(theme.textTheme.bodyMedium?.fontFamily, AppTheme.fontFamily);
    final card = theme.cardTheme.shape! as RoundedRectangleBorder;
    expect(card.borderRadius, BorderRadius.circular(AppRadius.card));
    expect(
      theme.filledButtonTheme.style?.shape?.resolve({}),
      isA<StadiumBorder>(),
    );
    expect(
      theme.filledButtonTheme.style?.minimumSize?.resolve({})?.height,
      52,
    );
  });

  testWidgets('aplikasi memakai tema bersama', (tester) async {
    await tester.pumpWidget(const TakarKuyApp());
    final context = tester.element(find.byType(Scaffold).first);

    expect(Theme.of(context).colorScheme.primary, AppColors.green);
    expect(Theme.of(context).scaffoldBackgroundColor, AppColors.canvas);
  });
}
