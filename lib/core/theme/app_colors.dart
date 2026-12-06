import 'package:flutter/material.dart';

/// Palet bersama TAKARKUY, disamakan dengan design system web (static/takarkuy/base.css).
/// Semua modul memakai warna dari sini, bukan menulis kode warna sendiri.
abstract final class AppColors {
  static const green = Color(0xFF0F3D2E);
  static const greenMid = Color(0xFF15503C);
  static const lime = Color(0xFFD4F45A);
  static const limeEnd = Color(0xFFAEE841);
  static const soft = Color(0xFFE6F5EC);
  static const sageSoft = Color(0xFFDCE7D7);
  static const cameraButton = Color(0xFFC9D6B5);
  static const line = Color(0xFFB8DCC7);
  static const border = Color(0xFFDCEBE2);
  static const canvas = Color(0xFFF2F8F4);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF10251C);
  static const muted = Color(0xFF5A6F64);
  // Spesifikasi #B85A14 hanya 4,16:1 di atas warnSoft; digelapkan sedikit agar teks pill 12sp lolos WCAG AA.
  static const warn = Color(0xFFA85210);
  static const warnSoft = Color(0xFFFDF0E6);
  static const danger = Color(0xFFB42318);
  static const dangerSoft = Color(0xFFFDECEA);
  static const unknown = Color(0xFF4A5A52);
  static const unknownSoft = Color(0xFFE9EEEB);

  /// Urutan: Energi, Protein, Karbo, Lemak.
  static const nutritionRings = [
    Color(0xFF4F86B8),
    Color(0xFF2F9E62),
    Color(0xFFC98A1B),
    Color(0xFFD0564F),
  ];
  static const nutritionRingTracks = [
    Color(0xFFDCE8F3),
    Color(0xFFD8EFE2),
    Color(0xFFF6E8CC),
    Color(0xFFF7DCDA),
  ];

  static const cardShadow = BoxShadow(
    color: Color(0x0F0F3D2E),
    blurRadius: 18,
    offset: Offset(0, 6),
  );
}

/// Radius standar design system.
abstract final class AppRadius {
  static const card = 20.0;
  static const inset = 14.0;
  static const input = 16.0;
  static const pill = 999.0;
}
