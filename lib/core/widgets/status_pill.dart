import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';

enum StatusPillTone { safe, warn, danger, neutral, pink, yellow }

/// Label status berbentuk pill; `expanded` membuatnya selebar induk (mis. di kartu resep).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.expanded = false,
  });

  final String label;
  final StatusPillTone tone;
  final IconData? icon;
  final bool expanded;

  static (Color, Color) colorsFor(StatusPillTone tone) => switch (tone) {
    StatusPillTone.safe => (AppColors.soft, AppColors.green),
    StatusPillTone.warn => (AppColors.warnSoft, AppColors.warn),
    StatusPillTone.danger => (AppColors.dangerSoft, AppColors.danger),
    StatusPillTone.neutral => (AppColors.unknownSoft, AppColors.unknown),
    StatusPillTone.pink => (AppColors.pinkSoft, AppColors.pinkText),
    StatusPillTone.yellow => (AppColors.yellowSoft, AppColors.warn),
  };

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = colorsFor(tone);
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: foreground,
      ),
    );
    return Container(
      width: expanded ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: foreground),
            const SizedBox(width: 5),
          ],
          Flexible(child: text),
        ],
      ),
    );
  }
}

/// Pill harga kuning cerah bergaya Kue Lapis Modern (`.price-pill`):
/// kontras tinggi (`#0E291D` di atas `#FFD633` / `#FFE054`), bertepi putih, tidak terpotong.
class PricePill extends StatelessWidget {
  const PricePill({
    super.key,
    required this.label,
    this.large = false,
  });

  final String label;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 14 : 10,
        vertical: large ? 7 : 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: AppColors.surface,
          width: large ? 2.5 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: AppColors.isDark ? 0.32 : 0.14),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: large ? 15.5 : 12.5,
          fontWeight: FontWeight.w800,
          height: 1.05,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: AppColors.yellowInk,
        ),
      ),
    );
  }
}
