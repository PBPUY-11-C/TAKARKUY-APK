import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

/// Kartu resep grid 2 kolom: foto inset, judul (maks 2 baris), label waktu makan,
/// harga di baris sendiri, dan pill status stok (hanya bila tersedia).
class RecipeGridCard extends StatelessWidget {
  const RecipeGridCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.price,
    this.statusLabel,
    this.statusTone = StatusPillTone.neutral,
    this.statusIcon,
    this.imageWidget,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String? price;
  final String? statusLabel;
  final StatusPillTone statusTone;
  final IconData? statusIcon;
  final Widget? imageWidget;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasStatus = statusLabel != null && statusLabel!.trim().isNotEmpty;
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
                  ColoredBox(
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
            padding: EdgeInsets.fromLTRB(4, 10, 4, hasStatus ? 8 : 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                if (price != null && price!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    price!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (hasStatus)
            StatusPill(
              label: statusLabel!,
              tone: statusTone,
              icon: statusIcon,
              expanded: true,
            ),
        ],
      ),
    );
  }
}
