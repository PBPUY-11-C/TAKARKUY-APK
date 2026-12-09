import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/pantry/data/pantry_repository.dart';

void main() {
  test('simpan ulang isi yang sama memakai operation_key yang sama', () async {
    final keys = <String>[];
    var calls = 0;
    final repo = PantryRepository(
      ApiClient(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          keys.add(jsonDecode(request.body)['operation_key'] as String);
          // Panggilan pertama gagal di sisi klien walau server mungkin sudah menyimpan.
          if (calls++ == 0) throw http.ClientException('putus');
          return http.Response('{"saved": 1}', 201);
        }),
      ),
    );
    final payload = {
      'source': 'ocr',
      'items': [
        {'name': 'Kopi', 'quantity': 1, 'unit': 'pack'},
      ],
    };

    await expectLater(repo.create(payload), throwsA(isA<ApiException>()));
    await repo.create(payload);
    await repo.create(payload);

    expect(keys[1], keys[0]);
    expect(keys[2], isNot(keys[0]));
  });
}
