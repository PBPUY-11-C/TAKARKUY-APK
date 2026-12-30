import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/api/api_config.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';
import 'package:takarkuy_apk/features/akun/screens/akun_page.dart';
import 'package:takarkuy_apk/main.dart';

void main() {
  test('alamat server bawaan adalah PWS dan path digabung tanpa garis miring ganda', () {
    expect(
      ApiConfig.baseUrl,
      'https://alfredo-nathaniel-takarkuy.pws.cs.ui.ac.id',
    );
    expect(
      ApiConfig.url('/api/planner/plans/'),
      'https://alfredo-nathaniel-takarkuy.pws.cs.ui.ac.id/api/planner/plans/',
    );
  });

  testWidgets('aplikasi menyediakan satu AuthState dan ApiClient bersama', (
    tester,
  ) async {
    final client = MockClient((_) async => http.Response('{}', 200));
    await tester.pumpWidget(TakarKuyApp(client: client));
    final context = tester.element(find.byType(Scaffold).first);

    expect(context.read<AuthState>().api, same(context.read<ApiClient>()));
  });

  test('GET mengirim header token dan membaca JSON', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response(
        jsonEncode([
          {'id': 'a1'},
        ]),
        200,
      );
    });
    final api = ApiClient(client: client, baseUrl: 'http://localhost:8000')
      ..token = 'abc123';

    expect(await api.get('/api/planner/plans/'), [
      {'id': 'a1'},
    ]);
    expect(sent.headers['authorization'], 'Token abc123');
    expect(sent.url.path, '/api/planner/plans/');
  });

  test('POST mengirim JSON dan membaca data sukses', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response(jsonEncode({'id': 'a1'}), 201);
    });
    final api = ApiClient(client: client, baseUrl: 'http://localhost:8000');

    expect(await api.post('/api/planner/plans/', {'budget': 150000}), {
      'id': 'a1',
    });
    expect(sent.headers['content-type'], 'application/json');
    expect(jsonDecode(sent.body), {'budget': 150000});
  });

  test('error API menjadi ApiException termasuk error per field', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'error': 'Periksa data.',
          'code': 'invalid',
          'fields': {
            'email': ['Format email salah.'],
          },
        }),
        400,
      ),
    );
    final api = ApiClient(client: client, baseUrl: 'http://localhost:8000');

    await expectLater(
      api.post('/api/auth/register/', {}),
      throwsA(
        isA<ApiException>()
            .having((error) => error.message, 'message', 'Periksa data.')
            .having((error) => error.code, 'code', 'invalid')
            .having((error) => error.fields?['email'], 'fields', [
              'Format email salah.',
            ]),
      ),
    );
  });

  test('pesan login legacy dan respons kosong logout ditangani', () async {
    final client = MockClient(
      (request) async => request.url.path.endsWith('/login/')
          ? http.Response(
              jsonEncode({'status': false, 'message': 'Kata sandi salah.'}),
              401,
            )
          : http.Response('', 204),
    );
    final api = ApiClient(client: client, baseUrl: 'http://localhost:8000');

    await expectLater(
      api.post('/api/auth/login/', {'username': 'attar', 'password': 'salah'}),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Kata sandi salah.',
        ),
      ),
    );
    expect(await api.post('/api/auth/logout/', const {}), isA<Map>());
  });

  test(
    'format tidak dikenal dan koneksi putus menjadi error yang ramah',
    () async {
      final invalidJson = ApiClient(
        client: MockClient((_) async => http.Response('<html>', 200)),
        baseUrl: 'http://localhost:8000',
      );
      final offline = ApiClient(
        client: MockClient(
          (_) => Future.error(http.ClientException('offline')),
        ),
        baseUrl: 'http://localhost:8000',
      );

      await expectLater(
        invalidJson.get('/api/x/'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.code,
            'code',
            'bad_response',
          ),
        ),
      );
      await expectLater(
        offline.get('/api/x/'),
        throwsA(
          isA<ApiException>().having((error) => error.code, 'code', 'network'),
        ),
      );
    },
  );

  test('baseUrl dengan garis miring di akhir tidak menghasilkan path ganda', () async {
    late http.BaseRequest sent;
    final api = ApiClient(
      client: MockClient((request) async {
        sent = request;
        return http.Response('{}', 200);
      }),
      baseUrl: 'http://localhost:8000//',
    );

    await api.get('/api/planner/plans/');
    expect(sent.url.toString(), 'http://localhost:8000/api/planner/plans/');
  });

  test('server yang tidak menjawab dalam batas waktu menjadi error network', () async {
    final api = ApiClient(
      client: MockClient((_) => Completer<http.Response>().future),
      baseUrl: 'http://localhost:8000',
      timeout: const Duration(milliseconds: 20),
    );

    await expectLater(
      api.get('/api/x/'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'network')),
    );
  });

  test('error membawa statusCode, retryAfter, rawData, dan aman dari tipe aneh', () async {
    final fromBody = ApiClient(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': 'Budget kurang.',
            'code': 'budget_too_low',
            'retry_after': 30,
            'result': {'minimum_budget': 90000},
          }),
          429,
        ),
      ),
      baseUrl: 'http://localhost:8000',
    );
    final oddTypes = ApiClient(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'error': 42, 'message': ['x'], 'code': false}),
          429,
          headers: {'retry-after': '12'},
        ),
      ),
      baseUrl: 'http://localhost:8000',
    );

    await expectLater(
      fromBody.post('/api/planner/plans/', {}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 429)
            .having((e) => e.retryAfter, 'retryAfter', 30)
            .having((e) => e.rawData?['result'], 'rawData', {'minimum_budget': 90000}),
      ),
    );
    await expectLater(
      oddTypes.get('/api/x/'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, 'message', 'Ada yang nggak beres (kode 429). Coba lagi, ya.')
            .having((e) => e.code, 'code', 'http_429')
            .having((e) => e.retryAfter, 'retryAfter', 12),
      ),
    );
  });

  test('token ditolak memicu onUnauthenticated, kecuali di login/logout', () async {
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/recipes/') {
          return http.Response('{"error": "Sesi habis.", "code": "not_authenticated"}', 403);
        }
        if (request.url.path == '/api/pantry/items/') return http.Response('', 401);
        return http.Response('{"error": "Salah.", "code": "not_authenticated"}', 403);
      }),
      baseUrl: 'http://localhost:8000',
    );
    var calls = 0;
    api.onUnauthenticated = () => calls++;

    for (final path in ['/api/recipes/', '/api/pantry/items/']) {
      await expectLater(api.get(path), throwsA(isA<ApiException>()));
    }
    expect(calls, 2);
    for (final path in ['/api/auth/login/', '/api/auth/logout/']) {
      await expectLater(api.post(path, {}), throwsA(isA<ApiException>()));
    }
    expect(calls, 2);
  });

  test('postMultipart mengirim berkas, field, token, dan memetakan error', () async {
    late http.Request sent;
    var fail = false;
    final api = ApiClient(
      client: MockClient((request) async {
        sent = request;
        if (fail) {
          return http.Response('{"error": "Foto terlalu besar.", "code": "too_large"}', 413);
        }
        return http.Response(jsonEncode({'items': []}), 200);
      }),
      baseUrl: 'http://localhost:8000',
    )..token = 'abc123';

    final result = await api.postMultipart(
      '/api/pantry/receipt/scan/',
      fieldName: 'image',
      bytes: [1, 2, 3],
      filename: 'struk.jpg',
      contentType: 'image/jpeg',
      fields: {'note': 'belanja'},
    );

    expect(result, {'items': []});
    expect(sent.method, 'POST');
    expect(sent.url.path, '/api/pantry/receipt/scan/');
    expect(sent.headers['authorization'], 'Token abc123');
    expect(sent.headers['accept'], 'application/json');
    expect(sent.headers['content-type'], startsWith('multipart/form-data'));
    final body = latin1.decode(sent.bodyBytes);
    expect(body, contains('name="image"; filename="struk.jpg"'));
    expect(body, contains('content-type: image/jpeg'));
    expect(body, contains('name="note"'));

    fail = true;
    await expectLater(
      api.postMultipart(
        '/api/pantry/receipt/scan/',
        fieldName: 'image',
        bytes: [1],
        filename: 'struk.jpg',
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'too_large')
            .having((e) => e.statusCode, 'statusCode', 413),
      ),
    );
  });

  test('gagal TLS atau koneksi apa pun menjadi ApiException, bukan lolos ke layar', () async {
    final api = ApiClient(
      client: MockClient((_) async => throw const FormatException('handshake')),
      baseUrl: 'http://localhost:8000',
    );
    await expectLater(
      api.get('/api/pantry/items/'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'network')),
    );
  });

  test('balasan 403 untuk token lama tidak mengeluarkan sesi yang baru', () async {
    final gate = Completer<http.Response>();
    final api = ApiClient(client: MockClient((_) => gate.future), baseUrl: 'http://localhost:8000')
      ..token = 'lama';
    var calls = 0;
    api.onUnauthenticated = () => calls++;
    final pending = expectLater(api.get('/api/pantry/items/'), throwsA(isA<ApiException>()));
    api.token = 'baru';
    gate.complete(http.Response('{"error": "Sesi habis.", "code": "not_authenticated"}', 403));
    await pending;
    expect(calls, 0);
  });

  testWidgets('sesi yang ditolak server di tengah pemakaian kembali ke login', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'takarkuy.planner.plans': '[]'});
    final client = MockClient(
      (_) async => http.Response(
        '{"error": "Token tidak valid.", "code": "not_authenticated"}',
        403,
      ),
    );
    await tester.pumpWidget(
      TakarKuyApp(client: client, initialToken: 'revoked-token'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AkunPage), findsOneWidget);
    expect(find.text('Sesimu sudah berakhir. Masuk lagi, ya.'), findsOneWidget);
    final storage = await SharedPreferences.getInstance();
    expect(storage.getKeys(), isEmpty);
  });
}
