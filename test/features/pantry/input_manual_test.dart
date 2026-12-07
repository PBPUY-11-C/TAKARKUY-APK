import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:takarkuy_apk/features/pantry/screens/input_manual.dart';

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Widget directPage() => const MaterialApp(home: InputManualPage());

Widget hostedPage(void Function(Object? result) onResult) => MaterialApp(
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () async => onResult(
            await Navigator.push<Object?>(
              context,
              MaterialPageRoute(
                builder: (_) => const InputManualPage(returnPayloadOnly: true),
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  ),
);

Future<void> tapSubmit(WidgetTester tester) async {
  final button = find.text('+ Tambah ke Pantry');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
}

void main() {
  final nameField = find.byType(TextField).at(0);
  final quantityField = find.byType(TextField).at(1);

  group('tampilan & validasi', () {
    testWidgets('menampilkan semua isian dan menolak input tidak valid', (
      tester,
    ) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(directPage());

      expect(find.text('Input manual'), findsOneWidget);
      await tapSubmit(tester);
      expect(find.text('Nama bahan makanan wajib diisi.'), findsOneWidget);
      expect(find.text('Jumlah wajib diisi.'), findsOneWidget);

      await tester.enterText(nameField, 'a');
      await tester.enterText(quantityField, '0');
      await tapSubmit(tester);
      expect(find.text('Nama bahan terlalu pendek.'), findsOneWidget);
      expect(find.text('Jumlah harus berupa angka lebih dari 0.'), findsOneWidget);

      await tester.enterText(nameField, 'Tempe');
      await tester.enterText(quantityField, '1.1234567');
      await tapSubmit(tester);
      expect(find.text('Jumlah maksimal 6 angka di belakang koma.'), findsOneWidget);
    });
  });

  group('hasil submit & 13 satuan', () {
    testWidgets('data valid menutup layar dan mendukung satuan papan', (
      tester,
    ) async {
      usePhoneScreen(tester);
      Object? result;
      await tester.pumpWidget(hostedPage((r) => result = r));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.enterText(nameField, '  Tempe   segar ');
      await tester.enterText(quantityField, '2,5');

      await tester.tap(find.text('gram (g)'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('papan'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('papan'));
      await tester.pumpAndSettle();

      await tapSubmit(tester);
      await tester.pumpAndSettle();

      expect(result, {
        'name': 'Tempe segar',
        'category': 'sayur_buah',
        'quantity': 2.5,
        'unit': 'papan',
        'location': 'chiller',
      });
    });

    testWidgets('mendukung pilihan lokasi simpan Freezer dan kategori chip', (
      tester,
    ) async {
      usePhoneScreen(tester);
      Object? result;
      await tester.pumpWidget(hostedPage((r) => result = r));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.enterText(nameField, 'Daging Sapi');
      await tester.enterText(quantityField, '500');
      await tester.ensureVisible(find.text('Daging & Seafood'));
      await tester.tap(find.text('Daging & Seafood'));
      await tester.ensureVisible(find.text('Freezer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Freezer'));
      await tester.pumpAndSettle();

      await tapSubmit(tester);
      await tester.pumpAndSettle();

      expect(result, {
        'name': 'Daging Sapi',
        'category': 'daging_seafood',
        'quantity': 500.0,
        'unit': 'g',
        'location': 'freezer',
      });
    });
  });
}
