import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

/// Kartu resep grid 2 kolom: foto inset, judul, satu baris meta, pill status selebar kartu.
class RecipeGridCard extends StatelessWidget {
  const RecipeGridCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.statusLabel,
    required this.statusTone,
    this.statusIcon,
    this.imageWidget,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String statusLabel;
  final StatusPillTone statusTone;
  final IconData? statusIcon;
  final Widget? imageWidget;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TakarCard(
      padding: const EdgeInsets.all(8),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.inset),
              child:
                  imageWidget ??
                  const ColoredBox(
                    color: AppColors.soft,
                    child: Icon(
                      Icons.restaurant_menu,
                      color: AppColors.green,
                      size: 32,
                    ),
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: AppColors.muted),
                ),
              ],
            ),
          ),
          StatusPill(
            label: statusLabel,
            tone: statusTone,
            icon: statusIcon,
            expanded: true,
          ),
        ],
      ),
    );
  }
}
