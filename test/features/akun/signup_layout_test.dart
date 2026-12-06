import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/ambient_auth_scaffold.dart';
import 'package:takarkuy_apk/features/akun/screens/signup_page.dart';

void main() {
  testWidgets('register memuat kelima isian pill dan tombol utama', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SignupPage()));

    expect(find.byType(AmbientAuthScaffold), findsOneWidget);
    expect(find.text('Buat Akun Baru'), findsOneWidget);
    expect(
      find.text('Satu akun untuk web dan aplikasi TAKARKUY.'),
      findsOneWidget,
    );
    for (final hint in [
      'Nama lengkap',
      'Username',
      'Alamat email',
      'Kata sandi',
      'Konfirmasi kata sandi',
    ]) {
      expect(find.text(hint), findsOneWidget);
    }
    expect(find.byType(TextFormField), findsNWidgets(5));
    final cta = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Buat Akun'),
    );
    expect(cta.style!.backgroundColor!.resolve({}), AppColors.green);
    expect(cta.style!.foregroundColor!.resolve({}), Colors.white);
    final email = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey('signup-email')),
        matching: find.byType(TextField),
      ),
    );
    expect(email.keyboardType, TextInputType.emailAddress);
  });

  testWidgets('aturan kata sandi cukup satu baris hint, tanpa deretan chip', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SignupPage()));
    expect(
      find.text('Minimal 8 karakter dengan huruf besar, angka & simbol.'),
      findsOneWidget,
    );
    for (final chip in ['Min 8', 'Kapital', 'Angka', 'Simbol', 'Cocok']) {
      expect(find.text(chip), findsNothing);
    }
  });

  testWidgets('form tetap dapat digulir saat keyboard terbuka di HP', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: const SignupPage(),
      ),
    );

    final action = find.widgetWithText(FilledButton, 'Buat Akun');
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    expect(action.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
