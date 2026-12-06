import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/main.dart';

void main() {
  test('warna inti sama dengan design system web', () {
    expect(AppColors.green, const Color(0xFF0F3D2E));
    expect(AppColors.lime, const Color(0xFFD4F45A));
    expect(AppColors.canvas, const Color(0xFFF2F8F4));
    expect(AppColors.ink, const Color(0xFF10251C));
    expect(AppColors.limeEnd, const Color(0xFFAEE841));
    expect(AppColors.sageSoft, const Color(0xFFDCE7D7));
    expect(AppColors.cameraButton, const Color(0xFFC9D6B5));
    expect(AppColors.unknown, const Color(0xFF4A5A52));
    expect(AppColors.unknownSoft, const Color(0xFFE9EEEB));
    expect(AppColors.nutritionRings, hasLength(4));
    expect(AppColors.nutritionRingTracks, hasLength(4));
  });

  test('teks pill warn di atas warnSoft lolos kontras WCAG AA', () {
    double contrast(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
    }

    expect(contrast(AppColors.warn, AppColors.warnSoft), greaterThanOrEqualTo(4.5));
    expect(contrast(AppColors.danger, AppColors.dangerSoft), greaterThanOrEqualTo(4.5));
    expect(contrast(AppColors.unknown, AppColors.unknownSoft), greaterThanOrEqualTo(4.5));
    expect(contrast(AppColors.green, AppColors.sageSoft), greaterThanOrEqualTo(4.5));
  });

  test('tema terang memakai hijau TAKARKUY sebagai warna utama', () {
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
