import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Palet bersama TAKARKUY, disamakan dengan design system web (static/takarkuy/base.css).
/// Semua modul memakai warna dari sini, bukan menulis kode warna sendiri.
abstract final class AppColors {
  static AppPalette _palette = AppPalette.light;

  /// Palet aktif; diganti oleh pengatur tampilan saat Mode Gelap dinyalakan.
  static AppPalette get palette => _palette;
  static void usePalette(AppPalette palette) => _palette = palette;

  static Color get green => _palette.green;
  static Color get greenMid => _palette.greenMid;
  static Color get lime => _palette.lime;
  static Color get limeEnd => _palette.limeEnd;
  static Color get soft => _palette.soft;
  static Color get sageSoft => _palette.sageSoft;
  static Color get cameraButton => _palette.cameraButton;
  static Color get line => _palette.line;
  static Color get border => _palette.border;
  static Color get canvas => _palette.canvas;
  static Color get surface => _palette.surface;
  static Color get ink => _palette.ink;
  static Color get muted => _palette.muted;
  static Color get warn => _palette.warn;
  static Color get warnSoft => _palette.warnSoft;
  static Color get danger => _palette.danger;
  static Color get dangerSoft => _palette.dangerSoft;
  static Color get unknown => _palette.unknown;
  static Color get unknownSoft => _palette.unknownSoft;

  /// Urutan: Energi, Protein, Karbo, Lemak.
  static List<Color> get nutritionRings => _palette.nutritionRings;
  static List<Color> get nutritionRingTracks => _palette.nutritionRingTracks;

  static bool get isDark => _palette.brightness == Brightness.dark;
  static Color get auroraTopRight => _palette.auroraTopRight;
  static Color get auroraTopLeft => _palette.auroraTopLeft;
  static Color get auroraBottom => _palette.auroraBottom;

  static BoxShadow get cardShadow => _palette.cardShadow;
}

/// Radius standar design system.
abstract final class AppRadius {
  static const card = 20.0;
  static const inset = 14.0;
  static const input = 16.0;
  static const pill = 999.0;
}
