import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/features/akun/screens/akun_page.dart';
import 'package:takarkuy_apk/features/akun/screens/signup_page.dart';
import 'package:takarkuy_apk/main.dart';

import 'login_validation_test.dart' show fillLogin;

/// Membuka aplikasi utuh langsung di [path], tanpa bergantung pada isi halaman awal.
Future<void> pumpAppAt(
  WidgetTester tester,
  String path, {
  http.Client? client,
}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(TakarKuyApp(client: client));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(path);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'kata sandi bisa ditampilkan dan disembunyikan tanpa mengubah isi',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AkunPage()));
      await fillLogin(tester, 'password', 'Rahasia42!');
      final input = find.descendant(
        of: find.byKey(const ValueKey('login-password')),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(input).obscureText, isTrue);
      await tester.tap(find.byTooltip('Tampilkan kata sandi'));
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(input).obscureText, isFalse);
      expect(tester.widget<EditableText>(input).controller.text, 'Rahasia42!');
      expect(tester.widget<EditableText>(input).enableSuggestions, isFalse);
      await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(input).obscureText, isTrue);
    },
  );

  testWidgets('ingat saya hanya berubah saat slide button diketuk', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AkunPage()));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.tap(find.text('Ingat saya'));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('login dan daftar bolak-balik tanpa menumpuk halaman login', (
    tester,
  ) async {
    await pumpAppAt(tester, AppRoutes.login);
    await fillLogin(tester, 'identifier', 'attar_rais');
    for (var index = 0; index < 2; index++) {
      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();
      expect(find.byType(SignupPage), findsOneWidget);
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.byType(SignupPage), findsNothing);
      expect(find.byType(AkunPage), findsOneWidget);
      expect(find.text('attar_rais'), findsOneWidget);
    }
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(AkunPage), findsNothing);
  });
}
