import 'package:flutter/material.dart';

import 'app_colors.dart' show AppRadius;
import 'app_palette.dart';

/// Tema dasar seluruh aplikasi: AppBar, tombol, input, kartu, chip, dan SnackBar langsung
/// berwarna TAKARKUY tanpa perlu diatur ulang di tiap modul.
abstract final class AppTheme {
  static const fontFamily = 'Plus Jakarta Sans';
  static final ThemeData light = _build(AppPalette.light);
  static final ThemeData dark = _build(AppPalette.dark);

  static ThemeData _build(AppPalette p) {
    final scheme = ColorScheme.fromSeed(
      brightness: p.brightness,
      seedColor: p.green,
      primary: p.green,
      onPrimary: p.surface,
      secondary: p.lime,
      onSecondary: p.green,
      surface: p.surface,
      onSurface: p.ink,
      error: p.danger,
    );
    const pill = StadiumBorder();
    const ctaSize = Size(64, 52);
    final inputRadius = BorderRadius.circular(AppRadius.input);
    return ThemeData(
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: p.canvas,
      // Header bersih di atas kanvas, tanpa blok hijau tua di tab utama.
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: p.ink,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: ctaSize,
          shape: pill,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.green,
          foregroundColor: p.surface,
          minimumSize: ctaSize,
          shape: pill,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.green,
          side: BorderSide(color: p.line),
          minimumSize: ctaSize,
          shape: pill,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.green,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: p.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: p.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: p.green, width: 2),
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: p.border),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.green,
        secondarySelectedColor: p.green,
        checkmarkColor: p.surface,
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          color: p.ink,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: fontFamily,
          color: p.surface,
          fontWeight: FontWeight.w700,
        ),
        side: BorderSide(color: p.border),
        shape: pill,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
