import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/dashboard/data/market_models.dart';
import 'package:takarkuy_apk/features/dashboard/providers/market_locator_provider.dart';
import 'package:takarkuy_apk/features/dashboard/screens/market_locator_page.dart';

http.Response _json(
  Object body, {
  int status = 200,
  Map<String, String> headers = const {},
}) => http.Response(jsonEncode(body), status, headers: headers);

Map<String, dynamic> _marketResponse({String source = 'osm'}) => {
  'source': source,
  'message': 'Menampilkan pasar di sekitar Depok.',
  'places': [
    {
      'id': 'osm-1',
      'name': 'Pasar Kemiri Muka',
      'kind': 'Pasar tradisional',
      'region': 'Depok',
      'address': 'Jl. Margonda Raya, Depok',
      'lat': -6.387,
      'lon': 106.832,
      'source_url': 'https://www.openstreetmap.org/node/1',
      'note': 'Buka pagi sampai sore',
      'distance_km': 1.2,
    },
  ],
};

void main() {
  group('MarketLocatorPage', () {
    testWidgets('mode pencarian wilayah hanya mengirim ?region= dan membuka peta', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final requests = <http.Request>[];
      Uri? launchedUri;
      final client = MockClient((request) async {
        requests.add(request);
        return _json(_marketResponse());
      });
      final repo = MarketRepository(
        ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MarketLocatorPage(
            repository: repo,
            launchExternalUrl: (uri) async {
              launchedUri = uri;
              return true;
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Depok');
      await tester.tap(find.text('Cari'));
      await tester.pumpAndSettle();

      expect(requests.single.url.path, '/api/dashboard/markets/');
      expect(requests.single.url.queryParameters, {'region': 'Depok'});
      expect(find.text('Pasar Kemiri Muka'), findsOneWidget);
      expect(find.text('OpenStreetMap'), findsOneWidget);
      expect(find.text('Terdekat - 1.2 km'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka Peta'));
      await tester.pumpAndSettle();

      expect(launchedUri.toString(), 'https://www.openstreetmap.org/node/1');
    });

    testWidgets('mode GPS hanya mengirim ?lat=&lon= tanpa region', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return _json(_marketResponse(source: 'curated'));
      });
      final repo = MarketRepository(
        ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MarketLocatorPage(
            repository: repo,
            locateDevice: () async => (lat: -6.39, lon: 106.82),
          ),
        ),
      );

      await tester.tap(find.text('Gunakan Lokasi Saya'));
      await tester.pumpAndSettle();

      expect(requests.single.url.queryParameters, {
        'lat': '-6.39',
        'lon': '106.82',
      });
      expect(find.text('Daftar Kurasi'), findsOneWidget);
      expect(find.text('Pasar Kemiri Muka'), findsOneWidget);
    });

    testWidgets('menangani error 400 dan 429 + Retry-After secara ramah', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      var attempt = 0;
      final client = MockClient((request) async {
        attempt++;
        if (attempt == 1) {
          return _json({'error': 'Lokasi di luar Indonesia.'}, status: 400);
        }
        return _json(
          {'error': 'Kuota pencarian pasar habis.'},
          status: 429,
          headers: {'retry-after': '45'},
        );
      });
      final repo = MarketRepository(
        ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      await tester.pumpWidget(
        MaterialApp(home: MarketLocatorPage(repository: repo)),
      );

      await tester.enterText(find.byType(TextField), 'Tokyo');
      await tester.tap(find.text('Cari'));
      await tester.pumpAndSettle();
      expect(find.text('Lokasi di luar Indonesia.'), findsOneWidget);

      await tester.tap(find.text('Cari'));
      await tester.pumpAndSettle();
      expect(
        find.text('Kuota pencarian pasar habis. Coba lagi dalam 45 detik.'),
        findsOneWidget,
      );
    });

    testWidgets('menampilkan pesan ramah saat izin lokasi ditolak', (
      tester,
    ) async {
      final repo = MarketRepository(
        ApiClient(
          client: MockClient((_) async => _json(_marketResponse())),
          baseUrl: 'https://api.test',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MarketLocatorPage(
            repository: repo,
            locateDevice: () async =>
                throw const LocationAccessException('Izin lokasi ditolak.'),
          ),
        ),
      );

      await tester.tap(find.text('Gunakan Lokasi Saya'));
      await tester.pumpAndSettle();

      expect(find.text('Izin lokasi ditolak.'), findsOneWidget);
    });
  });
}
