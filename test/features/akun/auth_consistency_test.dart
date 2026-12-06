import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/features/akun/screens/akun_page.dart';
import 'package:takarkuy_apk/features/akun/screens/signup_page.dart';

void main() {
  testWidgets('login dan register memakai gaya isian AppColors yang sama', (
    tester,
  ) async {
    Future<Map<String, Object?>> style(Widget page) async {
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField).first);
      final decoration = field.decoration!;
      return {
        'latar': tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        'isian': decoration.fillColor,
        'teks': field.style!.color,
        'placeholder': decoration.hintStyle!.color,
        'garis': decoration.enabledBorder!.borderSide.color,
        'fokus': decoration.focusedBorder!.borderSide.color,
        'error': decoration.errorStyle!.color,
      };
    }

    final login = await style(const AkunPage());
    final signup = await style(const SignupPage());
    expect(signup, login);
    expect(login['latar'], AppColors.surface);
    expect(login['teks'], AppColors.ink);
    expect(login['error'], AppColors.danger);
  });

  testWidgets('tombol kembali dan mata sandi punya label dan target 48px', (
    tester,
  ) async {
    for (final page in const [AkunPage(), SignupPage()]) {
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pumpAndSettle();
      Finder iconButton(String tooltip) => find
          .ancestor(
            of: find.byTooltip(tooltip),
            matching: find.byType(IconButton),
          )
          .first;
      final back = iconButton('Kembali');
      expect(back.hitTestable(), findsOneWidget);
      final eye = iconButton('Tampilkan kata sandi');
      for (final target in [back, eye]) {
        final size = tester.getSize(target);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    }
  });
}
