import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';

void main() {
  for (final offline in [false, true]) {
    test(
      'pemulihan sesi: ${offline ? 'offline mempertahankan token' : 'token dicabut dibersihkan'}',
      () async {
        SharedPreferences.setMockInitialValues({
          'takarkuy.auth.token': 'revoked-token',
          'takarkuy.auth.username': 'attar',
        });
        var requests = 0;
        final client = MockClient((request) async {
          requests++;
          expect(request.url.path, '/api/auth/profile/');
          expect(request.headers['authorization'], 'Token revoked-token');
          if (offline) throw http.ClientException('offline');
          return http.Response(
            jsonEncode({
              'error': 'Token tidak valid.',
              'code': 'not_authenticated',
            }),
            403,
          );
        });
        final api = ApiClient(client: client);
        final auth = AuthState(api);
        await auth.restoreSession();
        expect(requests, 1);
        expect(auth.isAuthenticated, offline);
        expect(api.token, offline ? 'revoked-token' : isNull);
        final storage = await SharedPreferences.getInstance();
        expect(
          storage.getString('takarkuy.auth.token'),
          offline ? 'revoked-token' : isNull,
        );
        expect(
          storage.getString('takarkuy.auth.username'),
          offline ? 'attar' : isNull,
        );
        if (!offline) {
          final reopened = AuthState(ApiClient(client: client));
          await reopened.restoreSession();
          expect(reopened.isAuthenticated, isFalse);
          expect(requests, 1);
        }
      },
    );
  }

  test('Ingat saya menyimpan dan memulihkan token lokal', () async {
    SharedPreferences.setMockInitialValues({});
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'status': true,
          'username': 'attarrais',
          'token': 'persisted-token',
        }),
        200,
      ),
    );
    final api = ApiClient(client: client, baseUrl: 'http://localhost:8000');
    final auth = AuthState(api);

    expect(
      await auth.login('attarrais', 'Rahasia!123', rememberMe: true),
      isTrue,
    );
    final restored = AuthState(
      ApiClient(client: client, baseUrl: 'http://localhost:8000'),
    );
    await restored.restoreSession();

    expect(restored.token, 'persisted-token');
    expect(restored.username, 'attarrais');
  });

  test('login menyimpan token dan username dari server', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response(
        jsonEncode({
          'status': true,
          'username': 'attarrais',
          'token': 'abc123',
        }),
        200,
      );
    });
    final api = ApiClient(client: client, baseUrl: 'http://localhost:8000');
    final auth = AuthState(api);

    expect(await auth.login('attar@example.com', 'Rahasia!123'), isTrue);

    expect(auth.isAuthenticated, isTrue);
    expect(auth.username, 'attarrais');
    expect(api.token, 'abc123');
    expect(jsonDecode(sent.body), {
      'username': 'attar@example.com',
      'password': 'Rahasia!123',
    });
  });

  test('login menyimpan pesan dan error per field dari server', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'error': 'Periksa formulir.',
          'code': 'invalid',
          'fields': {
            'username': ['Username tidak ditemukan.'],
          },
        }),
        400,
      ),
    );
    final auth = AuthState(
      ApiClient(client: client, baseUrl: 'http://localhost:8000'),
    );

    expect(await auth.login('salah', 'salah'), isFalse);

    expect(auth.isAuthenticated, isFalse);
    expect(auth.error, 'Periksa formulir.');
    expect(auth.fieldErrors['username'], 'Username tidak ditemukan.');
  });

  test(
    'register mengirim semua data dan logout mencabut token lokal',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/register/')) {
          return http.Response(
            jsonEncode({'status': true, 'username': 'attarrais'}),
            201,
          );
        }
        return http.Response('', 204);
      });
      final api = ApiClient(client: client, baseUrl: 'http://localhost:8000');
      final auth = AuthState(api, username: 'attarrais', token: 'abc123');

      expect(
        await auth.register({
          'full_name': 'Attar Rais',
          'username': 'attarrais',
          'email': 'attar@example.com',
          'password1': 'Rahasia!123',
          'password2': 'Rahasia!123',
        }),
        isTrue,
      );
      api.token = 'abc123';
      expect(await auth.logout(), isTrue);

      expect(requests.first.url.path, '/api/auth/register/');
      expect(jsonDecode(requests.first.body)['full_name'], 'Attar Rais');
      expect(requests.last.headers['authorization'], 'Token abc123');
      expect(auth.isAuthenticated, isFalse);
      expect(api.token, isNull);
    },
  );

  test(
    'profile mengirim Authorization Token dan menyimpan data server',
    () async {
      late http.Request sent;
      final client = MockClient((request) async {
        sent = request;
        return http.Response(
          jsonEncode({'username': 'attarrais', 'full_name': 'Attar Rais'}),
          200,
        );
      });
      final api = ApiClient(client: client, baseUrl: 'http://localhost:8000')
        ..token = 'abc123';
      final auth = AuthState(api, username: 'attarrais', token: 'abc123');

      expect(await auth.loadProfile(), isTrue);

      expect(sent.headers['authorization'], 'Token abc123');
      expect(auth.profile?['full_name'], 'Attar Rais');
    },
  );

  for (final body in [
    {'status': true, 'username': 'attar'},
    {'status': true, 'username': 'attar', 'token': ''},
    {'status': true, 'username': 'attar', 'token': 123},
    {'status': false, 'token': 'abc'},
  ]) {
    test('login menolak respons tanpa token valid: $body', () async {
      final auth = AuthState(
        ApiClient(
          client: MockClient((_) async => http.Response(jsonEncode(body), 200)),
          baseUrl: 'http://localhost:8000',
        ),
      );

      expect(await auth.login('attar', 'Rahasia!123'), isFalse);
      expect(auth.isAuthenticated, isFalse);
      expect(auth.api.token, isNull);
    });
  }

  const caches = {
    'takarkuy.planner.plans': '[]',
    'takarkuy.pantry.items': '[]',
    'takarkuy.recipes.catalog': '{}',
    'takarkuy.recipes.detail.RCP-01': '{}',
    'takarkuy.cooking.progress.RCP-01.2': '3',
  };

  Future<void> expectOnlyUnrelatedKeysLeft() async {
    final storage = await SharedPreferences.getInstance();
    expect(storage.getKeys(), {'other.app.key'});
  }

  test('logout membuang token dan semua cache offline akun', () async {
    SharedPreferences.setMockInitialValues({
      'takarkuy.auth.token': 'abc123',
      'takarkuy.auth.username': 'attar',
      ...caches,
      'other.app.key': 'tetap',
    });
    final auth = AuthState(
      ApiClient(
        client: MockClient((_) async => http.Response('', 204)),
        baseUrl: 'http://localhost:8000',
      ),
      token: 'abc123',
    );

    expect(await auth.logout(), isTrue);
    await expectOnlyUnrelatedKeysLeft();
  });

  test('handleSessionExpired membersihkan sesi, cache, dan memberi tahu listener', () async {
    SharedPreferences.setMockInitialValues({
      'takarkuy.auth.token': 'abc123',
      ...caches,
      'other.app.key': 'tetap',
    });
    final auth = AuthState(
      ApiClient(client: MockClient((_) async => http.Response('{}', 200))),
      username: 'attar',
      token: 'abc123',
    )..profile = {'username': 'attar'};
    var notified = 0;
    auth.addListener(() => notified++);

    await auth.handleSessionExpired();

    expect(auth.isAuthenticated, isFalse);
    expect(auth.username, isNull);
    expect(auth.profile, isNull);
    expect(auth.api.token, isNull);
    expect(notified, greaterThan(0));
    await expectOnlyUnrelatedKeysLeft();
  });

  for (final remembered in [true, false]) {
    test(
      'loadProfile menyinkronkan username baru${remembered ? ' ke sesi tersimpan' : ' tanpa menyimpan'}',
      () async {
        SharedPreferences.setMockInitialValues({
          if (remembered) 'takarkuy.auth.token': 'abc123',
          if (remembered) 'takarkuy.auth.username': 'lama',
        });
        final auth = AuthState(
          ApiClient(
            client: MockClient(
              (_) async => http.Response(jsonEncode({'username': 'baru'}), 200),
            ),
            baseUrl: 'http://localhost:8000',
          ),
          username: 'lama',
          token: 'abc123',
        );

        expect(await auth.loadProfile(), isTrue);
        expect(auth.username, 'baru');
        final storage = await SharedPreferences.getInstance();
        expect(
          storage.getString('takarkuy.auth.username'),
          remembered ? 'baru' : isNull,
        );
      },
    );
  }

  test('login langsung memuat profil untuk Beranda dan form Buat Rencana', () async {
    SharedPreferences.setMockInitialValues({});
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode(
          request.url.path == '/api/auth/profile/'
              ? {'username': 'attar', 'full_name': 'Attar', 'preferences': {'servings': 4}}
              : {'status': true, 'username': 'attar', 'token': 'abc123'},
        ),
        200,
      ),
    );
    final auth = AuthState(ApiClient(client: client));

    await auth.login('attar', 'Rahasia!123');
    await pumpEventQueue();

    expect(auth.profile?['full_name'], 'Attar');
  });
}
