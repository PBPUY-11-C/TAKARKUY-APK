import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/features/pantry/pantry_page.dart';
import 'package:takarkuy_apk/features/pantry/widgets/pantry_card.dart';

Widget cardHost({
  bool expanded = false,
  VoidCallback? onToggle,
  VoidCallback? onEdit,
  VoidCallback? onDiscard,
  String expiry = '1 hari lagi',
  StatusPillTone tone = StatusPillTone.warn,
  String expiryDate = '24 Nov 2026',
}) => MaterialApp(
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: PantryCard(
        name: 'Daging Ayam',
        quantity: '620 gram (g)',
        expiry: expiry,
        expiryTone: tone,
        category: 'Daging & Seafood',
        location: 'Kulkas',
        expiryDate: expiryDate,
        expanded: expanded,
        onToggle: onToggle ?? () {},
        onEdit: onEdit ?? () {},
        onDiscard: onDiscard,
        isExpired: onDiscard != null,
      ),
    ),
  ),
);

void main() {
  final today = DateTime(2026, 11, 23);

  group('PantryCard (order-card style)', () {
    testWidgets('menampilkan ringkasan: nama, pill status, jumlah, Ubah tanpa subjudul kategori/lokasi', (
      tester,
    ) async {
      await tester.pumpWidget(cardHost());

      expect(find.text('Daging Ayam'), findsOneWidget);
      expect(find.text('Daging & Seafood · Kulkas'), findsNothing);
      expect(find.text('1 hari lagi'), findsOneWidget);
      expect(find.text('620 gram (g)'), findsOneWidget);
      expect(find.text('Ubah'), findsOneWidget);
      expect(find.byType(StatusPill), findsOneWidget);
    });

    testWidgets('bahan kedaluwarsa bisa dibuang dan tetap bisa diubah', (tester) async {
      var edits = 0, discards = 0;
      await tester.pumpWidget(
        cardHost(
          expiry: 'Kedaluwarsa 2 hari lalu',
          tone: StatusPillTone.danger,
          onEdit: () => edits++,
          onDiscard: () => discards++,
        ),
      );
      await tester.tap(find.text('Ubah'));
      await tester.tap(find.text('Buang'));
      expect((edits, discards), (1, 1));
    });

    testWidgets('tertutup: tanggal kedaluwarsa tersembunyi, terbuka: tampil', (
      tester,
    ) async {
      await tester.pumpWidget(cardHost(expanded: false));
      expect(find.textContaining('24 Nov 2026'), findsNothing);

      await tester.pumpWidget(cardHost(expanded: true));
      await tester.pumpAndSettle();
      expect(find.textContaining('24 Nov 2026'), findsOneWidget);
    });

    testWidgets('ketuk Ubah dan kartu memanggil callback masing-masing', (
      tester,
    ) async {
      var toggles = 0, edits = 0;
      await tester.pumpWidget(
        cardHost(
          onToggle: () => toggles++,
          onEdit: () => edits++,
        ),
      );

      await tester.tap(find.text('Ubah'));
      await tester.pump();
      await tester.tap(find.text('Daging Ayam'));
      await tester.pump();

      expect(edits, 1);
      expect(toggles, 1);
    });
  });

  group('PantryItem (label & 13 satuan valid)', () {
    PantryItem item({
      double q = 620,
      String unit = 'gram (g)',
      DateTime? exp,
      int? daysRemaining,
      String? expiryStatus,
    }) => PantryItem(
      id: 'x',
      name: 'Tes',
      quantity: q,
      unit: unit,
      category: 'Lainnya',
      location: 'Kulkas',
      expiresOn: exp,
      daysRemaining: daysRemaining,
      expiryStatus: expiryStatus,
    );

    test('PantryOptions.units memuat semua 13 kode valid Django', () {
      expect(
        PantryOptions.units.map((u) => u.code),
        containsAll([
          'g',
          'kg',
          'ml',
          'liter',
          'buah',
          'butir',
          'ikat',
          'pack',
          'botol',
          'papan',
          'kotak',
          'bungkus',
          'pak',
        ]),
      );
      expect(PantryOptions.units.length, 13);
    });

    test('shortQuantityLabel memformat bulat & desimal', () {
      expect(item(q: 1.5, unit: 'liter').shortQuantityLabel, '1.5 liter');
    });

    test('days_remaining dan expiry_status WIB dari server diprioritaskan', () {
      final serverDriven = item(
        exp: DateTime(2026, 12, 30),
        daysRemaining: 0,
        expiryStatus: 'soon',
      );
      expect(serverDriven.expiryLabel(today), 'Hari ini');
      expect(serverDriven.effectiveExpiryStatus(today), 'soon');
    });

    test('expiryLabel fallback lokal: lewat, hari ini, mendatang, tanpa tanggal', () {
      expect(
        item(exp: DateTime(2026, 11, 21)).expiryLabel(today),
        'Kedaluwarsa 2 hari lalu',
      );
      expect(item(exp: DateTime(2026, 11, 23)).expiryLabel(today), 'Hari ini');
      expect(
        item(exp: DateTime(2026, 11, 24)).expiryLabel(today),
        '1 hari lagi',
      );
      expect(item().expiryLabel(today), 'Tanpa tanggal');
    });
  });
}
