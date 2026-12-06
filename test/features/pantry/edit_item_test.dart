import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takarkuy_apk/features/pantry/screens/edit_item.dart';

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

EditItemPage buildEditPage({
  String name = 'Tempe',
  double quantity = 2,
  String unit = 'papan',
  String category = 'Tahu, Tempe & Kacang',
  String location = 'Kulkas',
  DateTime? expiresOn,
}) => EditItemPage(
  name: name,
  quantity: quantity,
  unit: unit,
  category: category,
  location: location,
  expiresOn: expiresOn,
);

Widget directPage({
  String name = 'Tempe',
  double quantity = 2,
  String unit = 'papan',
  String category = 'Tahu, Tempe & Kacang',
  String location = 'Kulkas',
  DateTime? expiresOn,
}) => MaterialApp(
  home: buildEditPage(
    name: name,
    quantity: quantity,
    unit: unit,
    category: category,
    location: location,
    expiresOn: expiresOn,
  ),
);

Widget hostedPage(
  void Function(Object? result) onResult, {
  String name = 'Tempe',
  double quantity = 2,
  String unit = 'papan',
  String category = 'Tahu, Tempe & Kacang',
  String location = 'Kulkas',
  DateTime? expiresOn,
}) => MaterialApp(
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () async => onResult(
            await Navigator.push<Object?>(
              context,
              MaterialPageRoute(
                builder: (_) => buildEditPage(
                  name: name,
                  quantity: quantity,
                  unit: unit,
                  category: category,
                  location: location,
                  expiresOn: expiresOn,
                ),
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  ),
);

Future<void> tapSave(WidgetTester tester) async {
  final button = find.text('Simpan');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
}

void main() {
  final nameField = find.byType(TextField).at(0);
  final quantityField = find.byType(TextField).at(1);

  group('tampilan & anti silent corruption', () {
    testWidgets('mempertahankan satuan valid Django (papan, kotak, bungkus, pak)', (
      tester,
    ) async {
      usePhoneScreen(tester);
      for (final unit in ['papan', 'kotak', 'bungkus', 'pak']) {
        Object? result;
        await tester.pumpWidget(hostedPage((r) => result = r, unit: unit));
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.text(unit), findsOneWidget);
        await tapSave(tester);
        await tester.pumpAndSettle();

        expect((result as Map)['unit'], unit);
      }
    });

    testWidgets('mempertahankan kategori lama atau kosong tanpa menimpa ke Lainnya', (
      tester,
    ) async {
      usePhoneScreen(tester);
      Object? result;
      await tester.pumpWidget(
        hostedPage((r) => result = r, category: 'Sayuran (kategori lama)'),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Sayuran (kategori lama)'), findsOneWidget);
      await tapSave(tester);
      await tester.pumpAndSettle();
      expect((result as Map)['category'], 'Sayuran (kategori lama)');

      Object? emptyResult;
      await tester.pumpWidget(
        hostedPage((r) => emptyResult = r, category: ''),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tapSave(tester);
      await tester.pumpAndSettle();
      expect((emptyResult as Map)['category'], '');
    });
  });

  group('validasi', () {
    testWidgets('nama kosong, pendek, dan jumlah negatif / >6 desimal ditolak; 0 diizinkan pada edit', (
      tester,
    ) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(directPage());

      await tester.enterText(nameField, '');
      await tester.enterText(quantityField, '');
      await tapSave(tester);
      expect(find.text('Nama bahan wajib diisi.'), findsOneWidget);
      expect(find.text('Jumlah wajib diisi.'), findsOneWidget);

      await tester.enterText(nameField, 'a');
      await tester.enterText(quantityField, '-2');
      await tapSave(tester);
      expect(find.text('Nama bahan terlalu pendek.'), findsOneWidget);
      expect(find.text('Jumlah harus berupa angka 0 atau lebih.'), findsOneWidget);

      await tester.enterText(nameField, 'Tempe');
      await tester.enterText(quantityField, '1.1234567');
      await tapSave(tester);
      expect(find.text('Jumlah maksimal 6 angka di belakang koma.'), findsOneWidget);
    });

    testWidgets('jumlah 0 diterima pada halaman edit', (tester) async {
      usePhoneScreen(tester);
      Object? result;
      await tester.pumpWidget(hostedPage((r) => result = r));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.enterText(quantityField, '0');
      await tapSave(tester);
      await tester.pumpAndSettle();

      expect((result as Map)['quantity'], 0.0);
    });
  });

  group('hapus bahan & konfirmasi', () {
    testWidgets('konfirmasi hapus menampilkan pesan non-kontradiktif dan mengembalikan delete', (
      tester,
    ) async {
      usePhoneScreen(tester);
      Object? result;
      await tester.pumpWidget(hostedPage((r) => result = r));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Hapus'));
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus bahan dari Pantry?'), findsOneWidget);
      expect(find.textContaining('tidak dapat dibatalkan'), findsNothing);
      expect(find.textContaining('tombol Batal'), findsOneWidget);

      await tester.tap(find.text('Ya, hapus bahan'));
      await tester.pumpAndSettle();

      expect(result, {'action': 'delete'});
    });
  });
}
