import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/akun/screens/account_settings_page.dart';

void main() {
  for (final setting in AccountSetting.values) {
    testWidgets('simpan ${setting.title} dengan token', (tester) async {
      http.Request? sent;
      final api = ApiClient(
        baseUrl: 'http://localhost:8000',
        client: MockClient((request) async {
          sent = request;
          return http.Response('{}', 200);
        }),
      )..token = 'test-token';
      addTearDown(api.close);
      await tester.pumpWidget(
        Provider.value(
          value: api,
          child: MaterialApp(
            home: AccountSettingsPage(
              setting: setting,
              profile: const {
                'full_name': 'Penakar',
                'username': 'penakar',
                'email': 'test@example.com',
                'avatar': 'chef',
                'version': 3,
                'ingredient_choices': [
                  {'ingredient_code': 'TEMPE', 'name': 'Tempe'},
                  {'ingredient_code': 'WORTEL', 'name': 'Wortel'},
                ],
                'preferences': {
                  'targets': ['seimbang'],
                  'meal_types': ['sarapan'],
                  'servings': 2,
                  'avoided_ingredients': [
                    {'code': 'TEMPE', 'name': 'Tempe'},
                  ],
                },
              },
            ),
          ),
        ),
      );
      if (setting == AccountSetting.account) {
        final email = find.byType(TextFormField).at(2);
        final verification = find.text('Verifikasi perubahan email');
        expect(verification, findsNothing);
        await tester.enterText(email, 'baru@example.com');
        await tester.pumpAndSettle();
        expect(verification, findsOneWidget);
        final save = find.text('Simpan');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(find.text('Wajib diisi.'), findsOneWidget);
        expect(sent, isNull);
        await tester.enterText(find.byType(TextFormField).last, 'SandiLama1!');
      }
      if (setting == AccountSetting.password) {
        final fields = find.byType(TextFormField);
        final editors = find.byType(EditableText);
        const labels = [
          'kata sandi lama',
          'kata sandi baru',
          'konfirmasi kata sandi baru',
        ];
        for (var i = 0; i < labels.length; i++) {
          final show = find.byTooltip('Lihat ${labels[i]}');
          expect(
            tester.widget<EditableText>(editors.at(i)).obscureText,
            isTrue,
          );
          await tester.tap(show);
          await tester.pump();
          for (var j = 0; j < labels.length; j++) {
            expect(
              tester.widget<EditableText>(editors.at(j)).obscureText,
              j != i,
            );
          }
          await tester.tap(find.byTooltip('Sembunyikan ${labels[i]}'));
          await tester.pump();
        }
        await tester.enterText(fields.at(0), 'sandi-lama');
        await tester.enterText(fields.at(1), 'lemah');
        await tester.enterText(fields.at(2), 'beda');
        final save = find.text('Perbarui Sandi');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(find.text('Gunakan minimal 8 karakter.'), findsOneWidget);
        expect(find.text('Kata sandi belum cocok.'), findsOneWidget);
        expect(sent, isNull);

        await tester.enterText(fields.at(1), 'TestBaru34!');
        await tester.enterText(fields.at(2), 'TestBaru34!');
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpAndSettle();
          for (final label in [
            'Min 8',
            'Kapital',
            'Angka',
            'Simbol',
            'Cocok',
          ]) {
            expect(find.bySemanticsLabel('$label: terpenuhi'), findsOneWidget);
          }
        } finally {
          semantics.dispose();
        }
        expect(find.text('Kata sandi belum cocok.'), findsNothing);
      }
      if (setting == AccountSetting.preferences) {
        for (final label in [
          'Tinggi Protein',
          'Siang',
          'Telur',
          'Tambah porsi',
          'Tambah porsi',
        ]) {
          final control = label == 'Tambah porsi'
              ? find.byTooltip(label)
              : find.text(label);
          await tester.ensureVisible(control);
          await tester.tap(control);
          await tester.pumpAndSettle();
        }
        final search = find.byType(TextField);
        await tester.ensureVisible(search);
        await tester.enterText(search, 'wortel');
        await tester.pumpAndSettle();
        expect(find.text('Tempe'), findsOneWidget);
        await tester.ensureVisible(find.text('Tambah'));
        await tester.tap(find.text('Tambah'));
        await tester.pumpAndSettle();
        final chip = find.widgetWithText(InputChip, 'Tempe');
        final remove = find.descendant(
          of: chip,
          matching: find.byTooltip('Hapus bahan'),
        );
        await tester.ensureVisible(remove);
        await tester.tap(remove);
        await tester.pumpAndSettle();
      }
      final save = find.text(switch (setting) {
        AccountSetting.preferences => 'Simpan Preferensi Makanan',
        AccountSetting.password => 'Perbarui Sandi',
        AccountSetting.account => 'Simpan',
      });
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(sent?.url.path, '/api/auth/${setting.endpoint}/');
      expect(sent?.headers['authorization'], 'Token test-token');
      final body = jsonDecode(sent!.body) as Map<String, dynamic>;
      switch (setting) {
        case AccountSetting.account:
          expect(body['avatar'], 'chef');
          expect(body['email'], 'baru@example.com');
          expect(body['current_password'], 'SandiLama1!');
          expect(body['version'], 3);
        case AccountSetting.preferences:
          expect(body['servings'], 4);
          expect(body['targets'], ['tinggi_protein']);
          expect(body['meal_types'], ['sarapan', 'makan_siang']);
          expect(body['allergens'], ['telur']);
          expect(body['avoided_ingredients'], ['WORTEL']);
          expect(body['version'], 3);
        case AccountSetting.password:
          expect(body['old_password'], 'sandi-lama');
          expect(body['new_password2'], 'TestBaru34!');
      }
    });
  }
}
