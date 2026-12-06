import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/dashboard/data/my_recipe.dart';
import 'package:takarkuy_apk/features/dashboard/providers/my_recipes_provider.dart';
import 'package:takarkuy_apk/features/dashboard/screens/my_recipes_page.dart';
import 'package:takarkuy_apk/features/dashboard/widgets/recipe_form_sheet.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

Map<String, dynamic> _recipeJson({
  int id = 1,
  String nama = 'Sayur Sop Ibu',
  String waktuMakan = 'siang',
  int porsi = 2,
  int? harga = 18000,
}) => {
  'id': id,
  'nama': nama,
  'waktu_makan': waktuMakan,
  'porsi': porsi,
  'bahan': 'Wortel\nKentang',
  'langkah': 'Rebus air\nMasukkan sayur',
  'daftar_bahan': ['Wortel', 'Kentang'],
  'daftar_langkah': ['Rebus air', 'Masukkan sayur'],
  'estimasi_harga': harga,
};

void main() {
  group('MyRecipesProvider', () {
    test('CRUD list, create, update, delete berjalan konsisten', () async {
      final client = MockClient((request) async {
        if (request.method == 'GET' && request.url.path == '/api/dashboard/recipes/') {
          return _json([_recipeJson()]);
        }
        if (request.method == 'POST' && request.url.path == '/api/dashboard/recipes/') {
          return _json(_recipeJson(id: 2, nama: 'Tempe Orek'), 201);
        }
        if (request.method == 'POST' && request.url.path == '/api/dashboard/recipes/2/update/') {
          return _json(_recipeJson(id: 2, nama: 'Tempe Orek Pedas', porsi: 4));
        }
        if (request.method == 'POST' && request.url.path == '/api/dashboard/recipes/2/delete/') {
          return _json({'deleted': true});
        }
        return _json({'error': 'Not found'}, 404);
      });
      final provider = MyRecipesProvider(
        MyRecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
      );

      await provider.load();
      expect(provider.loading, isFalse);
      expect(provider.recipes.single.nama, 'Sayur Sop Ibu');

      await provider.create(
        const MyRecipeInput(
          nama: 'Tempe Orek',
          waktuMakan: 'malam',
          porsi: 2,
          bahan: 'Tempe',
          langkah: 'Tumis',
        ),
      );
      expect(provider.recipes.first.nama, 'Tempe Orek');

      await provider.update(
        2,
        const MyRecipeInput(
          nama: 'Tempe Orek Pedas',
          waktuMakan: 'malam',
          porsi: 4,
          bahan: 'Tempe\nCabai',
          langkah: 'Tumis',
        ),
      );
      expect(provider.recipes.first.nama, 'Tempe Orek Pedas');
      expect(provider.recipes.first.porsi, 4);

      await provider.delete(2);
      expect(provider.recipes.map((r) => r.id), [1]);
    });

    test('loading kembali false meski terjadi error tak terduga', () async {
      final client = MockClient((_) async => throw StateError('boom'));
      final provider = MyRecipesProvider(
        MyRecipeRepository(ApiClient(client: client, baseUrl: 'https://api.test')),
      );

      await expectLater(provider.load(), throwsStateError);
      expect(provider.loading, isFalse);
    });
  });

  group('MyRecipesPage & RecipeForm', () {
    testWidgets('menampilkan daftar resep dengan format Rupiah dari core', (
      tester,
    ) async {
      final client = MockClient(
        (_) async => _json([_recipeJson(harga: 25000)]),
      );
      final repo = MyRecipeRepository(
        ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      await tester.pumpWidget(MaterialApp(home: MyRecipesPage(repository: repo)));
      await tester.pumpAndSettle();

      expect(find.text('Sayur Sop Ibu'), findsOneWidget);
      expect(find.textContaining('Rp 25.000'), findsOneWidget);
    });

    testWidgets('error server pada kolom langsung hilang saat user mengetik ulang', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RecipeForm(
              onSubmit: (_) async {
                throw const ApiException(
                  'Periksa isian.',
                  statusCode: 400,
                  fields: {
                    'nama': [
                      {'message': 'Nama resep sudah dipakai.'},
                    ],
                  },
                );
              },
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'Soto Ayam');
      await tester.enterText(find.byType(TextFormField).at(3), 'Ayam');
      await tester.enterText(find.byType(TextFormField).at(4), 'Rebus');
      await tester.ensureVisible(find.text('Simpan resep'));
      await tester.tap(find.text('Simpan resep'));
      await tester.pumpAndSettle();

      expect(find.text('Nama resep sudah dipakai.'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), 'Soto Ayam Lamongan');
      await tester.pump();

      expect(find.text('Nama resep sudah dipakai.'), findsNothing);
    });
  });
}
