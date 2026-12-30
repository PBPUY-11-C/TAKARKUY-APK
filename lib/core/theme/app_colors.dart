import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Palet bersama TAKARKUY — Rancangan 3 "Kue Lapis Modern".
/// Semua modul memakai warna dari sini, bukan menulis kode warna sendiri.
abstract final class AppColors {
  static AppPalette _palette = AppPalette.light;

  /// Palet aktif; diganti oleh pengatur tampilan saat Mode Gelap dinyalakan.
  static AppPalette get palette => _palette;
  static void usePalette(AppPalette palette) => _palette = palette;

  static Color get green => _palette.green;
  static Color get greenMid => _palette.greenMid;
  static Color get onGreen => _palette.onGreen;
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

  /// Playful Jambu Pink (terang) / Calibrated Rose Pink (gelap).
  static Color get pink => _palette.pink;
  static Color get pinkSoft => _palette.pinkSoft;
  static Color get pinkBorder => _palette.pinkBorder;
  static Color get pinkText => _palette.pinkText;

  /// Sunny Yellow untuk price pill & highlight hangat.
  static Color get yellow => _palette.yellow;
  static Color get yellowSoft => _palette.yellowSoft;
  static Color get yellowInk => _palette.yellowInk;

  /// Gradien kartu Hero Spotlight & Emerald Budget Card.
  static List<Color> get heroGradient => _palette.heroGradient;
  static Color get heroBorder => _palette.heroBorder;
  static Color get heroInk => _palette.heroInk;
  static List<Color> get emeraldHeroGradient => _palette.emeraldHeroGradient;
  static Color get emeraldHeroBorder => _palette.emeraldHeroBorder;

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
