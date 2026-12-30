import 'package:flutter/material.dart';

import 'app_colors.dart' show AppRadius;
import 'app_palette.dart';

/// Tema dasar seluruh aplikasi — Kue Lapis Modern:
/// AppBar, tombol (52px), input, kartu, chip, dan SnackBar langsung memakai token TAKARKUY.
abstract final class AppTheme {
  static const fontFamily = 'Plus Jakarta Sans';
  static final ThemeData light = _build(AppPalette.light);
  static final ThemeData dark = _build(AppPalette.dark);

  static ThemeData _build(AppPalette p) {
    final scheme = ColorScheme.fromSeed(
      brightness: p.brightness,
      seedColor: p.green,
      primary: p.green,
      onPrimary: p.onGreen,
      secondary: p.pink,
      onSecondary: p.ink,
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
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: p.ink,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.green,
          foregroundColor: p.onGreen,
          minimumSize: ctaSize,
          shape: pill,
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.green,
          foregroundColor: p.onGreen,
          minimumSize: ctaSize,
          shape: pill,
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.green,
          backgroundColor: p.surface,
          side: BorderSide(color: p.line, width: 1.4),
          minimumSize: ctaSize,
          shape: pill,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: p.line, width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: p.line, width: 1.4),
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
          side: BorderSide(color: p.border, width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.green,
        secondarySelectedColor: p.green,
        checkmarkColor: p.onGreen,
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          color: p.ink,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: fontFamily,
          color: p.onGreen,
          fontWeight: FontWeight.w700,
        ),
        side: BorderSide(color: p.border, width: 1.2),
        shape: pill,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
