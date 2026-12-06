import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';

enum StatusPillTone { safe, warn, danger, neutral }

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
            Icon(icon, size: 16, color: foreground),
            const SizedBox(width: 6),
          ],
          Flexible(child: text),
        ],
      ),
    );
  }
}
