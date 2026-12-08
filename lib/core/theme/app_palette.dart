import 'package:flutter/material.dart';

/// Satu set warna TAKARKUY. [AppColors] membaca palet aktif (terang/gelap) dari sini.
@immutable
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.green,
    required this.greenMid,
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

  static const light = AppPalette(
    brightness: Brightness.light,
    green: Color(0xFF0F3D2E),
    greenMid: Color(0xFF15503C),
    lime: Color(0xFFD4F45A),
    limeEnd: Color(0xFFAEE841),
    soft: Color(0xFFE6F5EC),
    sageSoft: Color(0xFFDCE7D7),
    cameraButton: Color(0xFFC9D6B5),
    line: Color(0xFFB8DCC7),
    border: Color(0xFFDCEBE2),
    canvas: Color(0xFFF2F8F4),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF10251C),
    muted: Color(0xFF5A6F64),
    // Spesifikasi #B85A14 hanya 4,16:1 di atas warnSoft; digelapkan sedikit agar teks pill 12sp lolos WCAG AA.
    warn: Color(0xFFA85210),
    warnSoft: Color(0xFFFDF0E6),
    danger: Color(0xFFB42318),
    dangerSoft: Color(0xFFFDECEA),
    unknown: Color(0xFF4A5A52),
    unknownSoft: Color(0xFFE9EEEB),
    nutritionRings: [
      Color(0xFF4F86B8),
      Color(0xFF2F9E62),
      Color(0xFFC98A1B),
      Color(0xFFD0564F),
    ],
    nutritionRingTracks: [
      Color(0xFFDCE8F3),
      Color(0xFFD8EFE2),
      Color(0xFFF6E8CC),
      Color(0xFFF7DCDA),
    ],
    cardShadow: BoxShadow(
      color: Color(0x0F0F3D2E),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
    auroraTopRight: Color(0xFFBEEBD2),
    auroraTopLeft: Color(0xFFE0F79A),
    auroraBottom: Color(0xFFD2F0E5),
  );

  /// Mode gelap: `green` menjadi mint terang (teks/ikon/tombol) dan `surface` gelap
  /// menjadi warna teks di atasnya, sehingga pasangan lama tetap lolos WCAG AA.
  static const dark = AppPalette(
    brightness: Brightness.dark,
    green: Color(0xFF9FE3B9),
    greenMid: Color(0xFF6CCB97),
    lime: Color(0xFF2F3D0E),
    limeEnd: Color(0xFF3E5212),
    soft: Color(0xFF1D3328),
    sageSoft: Color(0xFF2A4636),
    cameraButton: Color(0xFF3A4A30),
    line: Color(0xFF3A5546),
    border: Color(0xFF26392F),
    canvas: Color(0xFF0E1813),
    surface: Color(0xFF15231C),
    ink: Color(0xFFE5F1EA),
    muted: Color(0xFFA2B7AB),
    warn: Color(0xFFF0A35E),
    warnSoft: Color(0xFF3A2512),
    danger: Color(0xFFFF8A80),
    dangerSoft: Color(0xFF3D1A17),
    unknown: Color(0xFFB5C4BC),
    unknownSoft: Color(0xFF26302B),
    nutritionRings: [
      Color(0xFF7FB2E0),
      Color(0xFF5FCB8F),
      Color(0xFFE5B04A),
      Color(0xFFF08A82),
    ],
    nutritionRingTracks: [
      Color(0xFF1E2E3D),
      Color(0xFF1C3326),
      Color(0xFF3A3018),
      Color(0xFF3D2423),
    ],
    cardShadow: BoxShadow(
      color: Color(0x33000000),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
    auroraTopRight: Color(0xFF174A37),
    auroraTopLeft: Color(0xFF2D4314),
    auroraBottom: Color(0xFF11352D),
  );
}
