import 'package:flutter/material.dart';

/// Satu set warna TAKARKUY — Rancangan 3 "Kue Lapis Modern".
/// [AppColors] membaca palet aktif (terang/gelap) dari sini.
@immutable
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.green,
    required this.greenMid,
    required this.onGreen,
    required this.lime,
    required this.limeEnd,
    required this.soft,
    required this.sageSoft,
    required this.cameraButton,
    required this.line,
    required this.border,
    required this.canvas,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.pink,
    required this.pinkSoft,
    required this.pinkBorder,
    required this.pinkText,
    required this.yellow,
    required this.yellowSoft,
    required this.yellowInk,
    required this.heroGradient,
    required this.heroBorder,
    required this.heroInk,
    required this.emeraldHeroGradient,
    required this.emeraldHeroBorder,
    required this.warn,
    required this.warnSoft,
    required this.danger,
    required this.dangerSoft,
    required this.unknown,
    required this.unknownSoft,
    required this.nutritionRings,
    required this.nutritionRingTracks,
    required this.cardShadow,
    required this.auroraTopRight,
    required this.auroraTopLeft,
    required this.auroraBottom,
  });

  final Brightness brightness;
  final Color green;
  final Color greenMid;
  final Color onGreen;
  final Color lime;
  final Color limeEnd;
  final Color soft;
  final Color sageSoft;
  final Color cameraButton;
  final Color line;
  final Color border;
  final Color canvas;
  final Color surface;
  final Color ink;
  final Color muted;

  /// Aksen Playful Jambu Pink (terkalibrasi di mode gelap).
  final Color pink;
  final Color pinkSoft;
  final Color pinkBorder;
  final Color pinkText;

  /// Aksen Sunny Yellow untuk price pill dan highlight hangat.
  final Color yellow;
  final Color yellowSoft;
  final Color yellowInk;

  /// Gradien & warna teks kartu Hero Spotlight ("Menu Hari Ini").
  final List<Color> heroGradient;
  final Color heroBorder;
  final Color heroInk;

  /// Gradien & border kartu Emerald Budget Card.
  final List<Color> emeraldHeroGradient;
  final Color emeraldHeroBorder;

  final Color warn;
  final Color warnSoft;
  final Color danger;
  final Color dangerSoft;
  final Color unknown;
  final Color unknownSoft;
  final List<Color> nutritionRings;
  final List<Color> nutritionRingTracks;
  final BoxShadow cardShadow;
  final Color auroraTopRight;
  final Color auroraTopLeft;
  final Color auroraBottom;

  /// Mode Terang — Kue Lapis Modern (Pandan Emerald + Playful Jambu Pink + Sunny Yellow).
  static const light = AppPalette(
    brightness: Brightness.light,
    green: Color(0xFF007043),
    greenMid: Color(0xFF005935),
    onGreen: Color(0xFFFFFFFF),
    // Kuning hangat cerah yang tetap lolos kontras >= 4.5:1 terhadap Pandan Emerald (#007043).
    lime: Color(0xFFFFE162),
    limeEnd: Color(0xFFFFD633),
    soft: Color(0xFFEBF8F1),
    sageSoft: Color(0xFFD5F0E1),
    cameraButton: Color(0xFFD5F0E1),
    line: Color(0xFFB6CBC0),
    border: Color(0xFFDCE7E0),
    canvas: Color(0xFFFAFBF9),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF0E291D),
    muted: Color(0xFF557063),
    pink: Color(0xFFFF94C6),
    pinkSoft: Color(0xFFFFF1F7),
    pinkBorder: Color(0xFFFFD8EB),
    pinkText: Color(0xFFB9266B),
    yellow: Color(0xFFFFD633),
    yellowSoft: Color(0xFFFFF8D9),
    yellowInk: Color(0xFF0E291D),
    heroGradient: [Color(0xFFFF94C6), Color(0xFFFFB7D8)],
    heroBorder: Color(0x00000000),
    heroInk: Color(0xFF0E291D),
    emeraldHeroGradient: [Color(0xFF007043), Color(0xFF005935)],
    emeraldHeroBorder: Color(0x00000000),
    // Digelapkan tipis dari #AE6500/#CF3023 agar pill 12sp di atas warnSoft/dangerSoft lolos WCAG AA (>= 4.5:1).
    warn: Color(0xFF9E5B00),
    warnSoft: Color(0xFFFFF4D6),
    danger: Color(0xFFCA2D20),
    dangerSoft: Color(0xFFFDECEB),
    unknown: Color(0xFF4A5A52),
    unknownSoft: Color(0xFFE9EEEB),
    nutritionRings: [
      Color(0xFF007043),
      Color(0xFFD8438A),
      Color(0xFFC98A1B),
      Color(0xFF3E7CB1),
    ],
    nutritionRingTracks: [
      Color(0xFFD5F0E1),
      Color(0xFFFFD8EB),
      Color(0xFFFFF4D6),
      Color(0xFFDCE8F3),
    ],
    cardShadow: BoxShadow(
      color: Color(0x100E291D),
      blurRadius: 16,
      offset: Offset(0, 5),
    ),
    auroraTopRight: Color(0xFFD5F0E1),
    auroraTopLeft: Color(0xFFFFF1F7),
    auroraBottom: Color(0xFFEBF8F1),
  );

  /// Mode Gelap terkalibrasi — Velvety Charcoal-Emerald + Calibrated Rose Pink
  /// (tanpa blok neon pink menyilaukan & tanpa maroon keruh).
  static const dark = AppPalette(
    brightness: Brightness.dark,
    green: Color(0xFF2EC47F),
    greenMid: Color(0xFF42D691),
    onGreen: Color(0xFF071D13),
    lime: Color(0xFF2B2512),
    limeEnd: Color(0xFF3A3218),
    soft: Color(0xFF16261F),
    sageSoft: Color(0xFF243D32),
    cameraButton: Color(0xFF243D32),
    line: Color(0xFF375346),
    border: Color(0xFF263B31),
    canvas: Color(0xFF0E1512),
    surface: Color(0xFF15201B),
    ink: Color(0xFFF2F7F4),
    muted: Color(0xFF95ACA0),
    pink: Color(0xFFFF9BC8),
    pinkSoft: Color(0xFF221B21),
    pinkBorder: Color(0xFF59394C),
    pinkText: Color(0xFFFFC2DF),
    yellow: Color(0xFFFFE054),
    yellowSoft: Color(0xFF2B2512),
    yellowInk: Color(0xFF0E291D),
    heroGradient: [Color(0xFF261D24), Color(0xFF32212E), Color(0xFF1C2B24)],
    heroBorder: Color(0xFF59394C),
    heroInk: Color(0xFFFAF4F7),
    emeraldHeroGradient: [Color(0xFF104930), Color(0xFF165D3F)],
    emeraldHeroBorder: Color(0xFF247A54),
    warn: Color(0xFFFFC266),
    warnSoft: Color(0xFF2B2212),
    danger: Color(0xFFFF8A9E),
    dangerSoft: Color(0xFF2B1A20),
    unknown: Color(0xFFB5C4BC),
    unknownSoft: Color(0xFF223029),
    nutritionRings: [
      Color(0xFF2EC47F),
      Color(0xFFFF9BC8),
      Color(0xFFFFE054),
      Color(0xFF7FB2E0),
    ],
    nutritionRingTracks: [
      Color(0xFF173828),
      Color(0xFF382332),
      Color(0xFF332B14),
      Color(0xFF1E2E3D),
    ],
    cardShadow: BoxShadow(
      color: Color(0x4D000000),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
    auroraTopRight: Color(0xFF15382A),
    auroraTopLeft: Color(0xFF2D1E2A),
    auroraBottom: Color(0xFF122B22),
  );
}
