import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_appearance.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/theme/app_palette.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';

void main() {
  runApp(const TakarKuyApp());
}

/// Akar aplikasi: token auth, klien API, tema, dan router dibuat sekali untuk semua modul.
class TakarKuyApp extends StatefulWidget {
  const TakarKuyApp({
    super.key,
    this.client,
    this.initialToken,
    this.initialUsername,
  });

  final http.Client? client;
  final String? initialToken;
  final String? initialUsername;

  @override
  State<TakarKuyApp> createState() => _TakarKuyAppState();
}

class _TakarKuyAppState extends State<TakarKuyApp> {
  // AuthState/router dibuat sekali agar token dan route guard tidak hilang saat rebuild.
  late final ApiClient _api = ApiClient(client: widget.client);
  late final AuthState _auth = AuthState(
    _api,
    token: widget.initialToken,
    username: widget.initialUsername,
  );
  late final GoRouter _router = createAppRouter(_auth);
  final _appearance = AppAppearanceController();

  @override
  void initState() {
    super.initState();
    _api.onUnauthenticated = () {
      unawaited(_auth.handleSessionExpired());
      // Tanpa pesan ini pengguna mendadak ada di halaman masuk tanpa tahu sebabnya.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final context = _router.routerDelegate.navigatorKey.currentContext;
        if (context != null && context.mounted) {
          showAppSnackBar(context, 'Sesimu sudah berakhir. Masuk lagi, ya.');
        }
      });
    };
    if (widget.initialToken == null) _auth.restoreSession();
    // Palet bersifat global (statis); mulai dari terang agar tidak terbawa dari sesi/tes lain.
    AppColors.usePalette(AppPalette.light);
    _appearance.addListener(_applyAppearance);
    _appearance.load();
  }

  void _applyAppearance() {
    final palette = _appearance.isDark ? AppPalette.dark : AppPalette.light;
    if (AppColors.palette == palette) return setState(() {});
    AppColors.usePalette(palette);
    setState(() {});
    // Widget const di seluruh pohon tidak ikut rebuild sendiri; tandai semuanya agar
    // warna AppColors yang baru terbaca, tanpa kehilangan state/navigasi.
    void markAll(Element element) {
      element.markNeedsBuild();
      element.visitChildren(markAll);
    }

    if (mounted) (context as Element).visitChildren(markAll);
  }

  @override
  void dispose() {
    _appearance.dispose();
    _router.dispose();
    _auth.dispose();
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: _api),
        ChangeNotifierProvider<AuthState>.value(value: _auth),
        ChangeNotifierProvider<AppAppearanceController>.value(
          value: _appearance,
        ),
      ],
      child: MaterialApp.router(
        title: 'TAKARKUY',
        debugShowCheckedModeBanner: false,
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _appearance.themeMode,
        routerConfig: _router,
        builder: (context, child) {
          final media = MediaQuery.of(context);
          // Ukuran teks pilihan pengguna dikalikan skala aksesibilitas sistem.
          return MediaQuery(
            data: media.copyWith(
              textScaler: TextScaler.linear(
                media.textScaler.scale(1) * _appearance.textSize.factor,
              ),
            ),
            child: child!,
          );
        },
      ),
    );
  }
}
