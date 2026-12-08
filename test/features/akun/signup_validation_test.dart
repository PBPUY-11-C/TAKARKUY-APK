import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takarkuy_apk/features/akun/screens/signup_page.dart';

Future<void> fillField(WidgetTester tester, String id, String value) async {
  final field = find.byKey(ValueKey('signup-$id'));
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

Future<void> fillValidForm(WidgetTester tester) async {
  await fillField(tester, 'name', 'Attar Rais');
  await fillField(tester, 'username', 'attar_rais');
  await fillField(tester, 'email', 'attar@example.com');
  await fillField(tester, 'password', 'DapurKuy42!');
  await fillField(tester, 'confirmation', 'DapurKuy42!');
}

Future<void> submitForm(WidgetTester tester) async {
  final button = find.widgetWithText(FilledButton, 'Buat Akun');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('form kosong menampilkan kesalahan sesuai kolom', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SignupPage()));
    await submitForm(tester);

    for (final message in [
      'Nama lengkap wajib diisi.',
      'Username wajib diisi.',
      'Format email belum benar.',
      'Kata sandi wajib diisi.',
      'Konfirmasi kata sandi wajib diisi.',
    ]) {
      expect(find.text(message), findsOneWidget);
    }
  });

  testWidgets('username, email, dan konfirmasi yang salah ditolak', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SignupPage()));
    await fillValidForm(tester);
    await fillField(tester, 'username', 'att@r');
    await fillField(tester, 'email', 'attar @example.com');
    await fillField(tester, 'confirmation', 'Berbeda42!');
    await submitForm(tester);

    expect(
      find.text('Gunakan 3–30 huruf, angka, titik, _ atau -.'),
      findsOneWidget,
    );
    expect(find.text('Format email belum benar.'), findsOneWidget);
    expect(find.text('Kata sandi belum cocok.'), findsOneWidget);
    expect(find.text('Pendaftaran belum tersedia'), findsNothing);
  });

  for (final entry in {
    'Kuy1!': 'Minimal 8 karakter.',
    'dapurku42!': 'Tambahkan huruf kapital.',
    'DapurKuy!!': 'Tambahkan angka.',
    'DapurKuy42': 'Tambahkan simbol.',
  }.entries) {
    testWidgets('kata sandi ${entry.value} ditolak', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SignupPage()));
      await fillValidForm(tester);
      await fillField(tester, 'password', entry.key);
      await fillField(tester, 'confirmation', entry.key);
      await submitForm(tester);
      expect(find.text(entry.value), findsOneWidget);
    });
  }
}
