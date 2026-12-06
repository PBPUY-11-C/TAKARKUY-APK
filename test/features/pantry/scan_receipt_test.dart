import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/pantry/data/pantry_repository.dart';
import 'package:takarkuy_apk/features/pantry/screens/scan_receipt.dart';

void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  group('Tahap 1 — Kamera Viewfinder', () {
    testWidgets('menampilkan header Pindai Struk, kartu tips, tombol Galeri & Flash', (
      tester,
    ) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(
        const MaterialApp(home: ScanReceiptPage(enableCamera: false)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pindai Struk'), findsOneWidget);
      expect(find.text('Yuk, pindai struk belanjamu!'), findsOneWidget);
      expect(find.text('Galeri'), findsOneWidget);
      expect(find.text('Flash'), findsOneWidget);
    });

    testWidgets('tombol ? membuka Panduan Foto Struk', (tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(
        const MaterialApp(home: ScanReceiptPage(enableCamera: false)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Panduan foto struk'));
      await tester.pumpAndSettle();

      expect(find.text('Panduan Foto Struk'), findsOneWidget);
      expect(find.text('Dapat Dipindai'), findsOneWidget);
    });
  });

  group('Tahap 2 — Upload OCR & Review/Edit', () {
    testWidgets('memilih foto dari Galeri mengirim multipart OCR lalu menampilkan baris yang bisa diedit dan disimpan', (
      tester,
    ) async {
      usePhoneScreen(tester);
      Object? savedResult;
      http.Request? scanReq;
      final client = MockClient((request) async {
        scanReq = request;
        return http.Response(
          jsonEncode({
            'items': [
              {
                'raw': 'BAYAM IKAT',
                'name': 'Bayam',
                'quantity': 2,
                'unit': 'ikat',
                'ingredient_code': 'BAYAM',
                'method': 'gemini',
              },
            ],
            'ai_usage': const [],
          }),
          200,
        );
      });
      final repo = PantryRepository(
        ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  savedResult = await Navigator.push<Object?>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ScanReceiptPage(
                        repository: repo,
                        enableCamera: false,
                        returnPayloadOnly: true,
                        pickPhoto: (_) async => (
                          bytes: const [137, 80, 78, 71, 1, 2, 3],
                          filename: 'struk.png',
                          contentType: 'image/png',
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Galeri'));
      await tester.pumpAndSettle();

      expect(scanReq, isNotNull);
      expect(scanReq!.url.path, '/api/pantry/receipt/scan/');
      expect(find.text('Periksa Hasil Struk'), findsOneWidget);
      expect(find.text('struk.png'), findsOneWidget);
      expect(find.text('1 bahan'), findsOneWidget);
      expect(find.text('ikat'), findsOneWidget);

      await tester.tap(find.text('Simpan ke Pantry'));
      await tester.pumpAndSettle();

      expect(savedResult, {
        'source': 'ocr',
        'items': [
          {
            'name': 'Bayam',
            'quantity': 2.0,
            'unit': 'ikat',
            'starting_on': null,
            'original_name': 'BAYAM IKAT',
            'ingredient_code': 'BAYAM',
          },
        ],
      });
    });

    testWidgets('error OCR dari server menampilkan pesan ramah via SnackBar', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'error': 'Pemindaian cadangan belum tersedia.'}),
          503,
        ),
      );
      final repo = PantryRepository(
        ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ScanReceiptPage(
            repository: repo,
            enableCamera: false,
            pickPhoto: (_) async => (
              bytes: const [1, 2, 3],
              filename: 'struk.jpg',
              contentType: 'image/jpeg',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Galeri'));
      await tester.pumpAndSettle();

      expect(find.text('Pemindaian cadangan belum tersedia.'), findsOneWidget);
    });
  });
}
