import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_appearance.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';
import 'package:takarkuy_apk/features/akun/screens/settings_page.dart';

void main() {
  testWidgets('Pengaturan mengubah Mode Gelap dan ukuran teks', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final appearance = AppAppearanceController();
    final auth = AuthState(
      ApiClient(client: MockClient((_) async => http.Response('{}', 200))),
      token: 't',
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: appearance),
        ],
        child: const MaterialApp(home: SettingsPage()),
      ),
    );

    expect(find.text('TAMPILAN'), findsOneWidget);
    await tester.tap(find.text('Mode Gelap'));
    await tester.pumpAndSettle();
    expect(appearance.isDark, isTrue);
    expect(find.text('Tampilan gelap aktif'), findsOneWidget);

    for (final size in AppTextSize.values) {
      expect(
        find.bySemanticsLabel('Ukuran teks ${size.label}'),
        findsOneWidget,
      );
    }
    await tester.tap(find.bySemanticsLabel('Ukuran teks Ekstra Besar'));
    await tester.pumpAndSettle();
    expect(appearance.textSize, AppTextSize.ekstraBesar);

    final storage = await SharedPreferences.getInstance();
    expect(storage.getBool(AppAppearanceController.darkKey), isTrue);
    expect(
      storage.getString(AppAppearanceController.textSizeKey),
      'ekstraBesar',
    );
  });
}
