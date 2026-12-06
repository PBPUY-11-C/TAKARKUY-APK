import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takarkuy_apk/features/akun/screens/akun_page.dart';
import 'package:takarkuy_apk/features/akun/screens/signup_page.dart';

import 'signup_validation_test.dart' show fillField, fillValidForm, submitForm;

void main() {
  testWidgets('tombol mata hanya mengubah visibilitas kolom terkait', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SignupPage()));
    await fillField(tester, 'password', 'DapurKuy42!');
    await fillField(tester, 'confirmation', 'DapurKuy42!');

    Finder input(String id) => find.descendant(
      of: find.byKey(ValueKey('signup-$id')),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(input('password')).obscureText, isTrue);
    await tester.ensureVisible(find.byTooltip('Tampilkan kata sandi'));
    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(input('password')).obscureText, isFalse);
    expect(
      tester.widget<EditableText>(input('confirmation')).obscureText,
      isTrue,
    );
    expect(
      tester.widget<EditableText>(input('password')).controller.text,
      'DapurKuy42!',
    );

    await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(input('password')).obscureText, isTrue);
  });

  testWidgets(
    'syarat menampilkan ringkasan ketentuan dan tidak otomatis mencentang',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SignupPage()));
      await tester.ensureVisible(find.byKey(const ValueKey('signup-terms')));
      await tester.tap(find.byKey(const ValueKey('signup-terms')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Syarat & Ketentuan TAKARKUY'), findsOneWidget);
      expect(
        find.textContaining('Dokumen akan tersedia', findRichText: true),
        findsNothing,
      );
      for (final point in ['perkiraan', 'alergi', 'kata sandi', 'cabut']) {
        expect(
          find.textContaining(point, findRichText: true),
          findsWidgets,
          reason: 'ringkasan wajib menyebut "$point"',
        );
      }
      await tester.tap(find.text('Mengerti'));
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    },
  );

  testWidgets(
    'submit valid tanpa provider menjelaskan layanan akun belum tersedia',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SignupPage()));
      await fillValidForm(tester);
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await submitForm(tester);
      expect(find.text('Layanan akun belum tersedia.'), findsOneWidget);
      expect(find.text('Attar Rais'), findsOneWidget);
    },
  );

  testWidgets('aksi selesai di keyboard memvalidasi formulir', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SignupPage()));
    await fillField(tester, 'confirmation', 'Berbeda42!');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Isi nama lengkapmu.'), findsOneWidget);
  });

  testWidgets('tautan Masuk dari layar mandiri membuka login', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.pushNamed(context, '/signup'),
              child: const Text('Buka Register'),
            ),
          ),
        ),
        routes: {
          '/signup': (_) => const SignupPage(),
          '/login': (_) => const AkunPage(),
        },
      ),
    );
    await tester.tap(find.text('Buka Register'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(AkunPage), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Buka Register'), findsOneWidget);
  });
}
