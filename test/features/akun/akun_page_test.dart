import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/ambient_auth_scaffold.dart';
import 'package:takarkuy_apk/features/akun/screens/akun_page.dart';

void main() {
  testWidgets('login memakai AmbientAuthScaffold tanpa label bertumpuk', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AkunPage()));

    expect(find.byType(AmbientAuthScaffold), findsOneWidget);
    expect(find.text('Masak hemat mulai dari dapurmu'), findsOneWidget);
    expect(
      find.text('Masuk untuk atur rencana makan dan stok Pantry-mu.'),
      findsOneWidget,
    );
    expect(find.text('Username atau email'), findsOneWidget);
    expect(find.text('Kata sandi'), findsOneWidget);
    // Label lama di atas kolom sudah tidak ada.
    expect(find.text('Email atau Username'), findsNothing);
    expect(find.text('Ingat aku'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets('kolom login berbentuk pill 54-56px dan CTA lime selebar layar', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AkunPage()));
    for (final id in ['identifier', 'password']) {
      final height = tester
          .getSize(
            find.descendant(
              of: find.byKey(ValueKey('login-$id')),
              matching: find.byType(InputDecorator),
            ),
          )
          .height;
      expect(height, inInclusiveRange(54, 56));
      final field = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(ValueKey('login-$id')),
          matching: find.byType(TextField),
        ),
      );
      final border = field.decoration!.enabledBorder as OutlineInputBorder;
      expect(border.borderRadius, BorderRadius.circular(AppRadius.pill));
    }
    final cta = find.widgetWithText(FilledButton, 'Masuk');
    final button = tester.widget<FilledButton>(cta);
    expect(button.style!.backgroundColor!.resolve({}), AppColors.lime);
    expect(button.style!.foregroundColor!.resolve({}), AppColors.green);
    expect(tester.getSize(cta).height, greaterThanOrEqualTo(52));
    expect(
      tester.getSize(cta).width,
      tester.getSize(find.byKey(const ValueKey('login-identifier'))).width,
    );
  });

  testWidgets(
    'login dapat dipakai dengan keyboard dan teks besar di HP kecil',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          ),
          home: const AkunPage(),
        ),
      );
      final button = find.widgetWithText(FilledButton, 'Masuk');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
