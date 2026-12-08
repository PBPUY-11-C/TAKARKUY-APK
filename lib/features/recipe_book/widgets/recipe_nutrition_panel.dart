import 'package:flutter/material.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';

import '../data/recipe_models.dart';

/// Kartu visualisasi 4 makro gizi (Kalori, Protein, Karbohidrat, Lemak) per 1 porsi
/// dengan bar progres beranimasi `TweenAnimationBuilder`.
class RecipeNutritionPanel extends StatelessWidget {
  const RecipeNutritionPanel({
    super.key,
    required this.nutrition,
    required this.servings,
  });

  final RecipeNutrition nutrition;
  final int servings;

  // Acuan Angka Kecukupan Gizi (AKG) harian dewasa rata-rata Indonesia.
  static const _dailyCalories = 2150.0;
  static const _dailyProtein = 60.0;
  static const _dailyCarbs = 325.0;
  static const _dailyFat = 67.0;

  double? _perServingValue(double? total) {
    if (total == null) return null;
    final divisor = servings > 0 ? servings : 1;
    return total / divisor;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Estimasi Gizi',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'Per 1 porsi',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.green,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!nutrition.hasAnyData)
            Text(
              'Data gizi bahan untuk resep ini belum lengkap.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            )
          else ...[
            _MacroBarRow(
              label: 'Energi',
              unit: 'kkal',
              value: _perServingValue(nutrition.calories),
              dailyTarget: _dailyCalories,
              barColor: AppColors.green,
            ),
            const SizedBox(height: 12),
            _MacroBarRow(
              label: 'Protein',
              unit: 'g',
              value: _perServingValue(nutrition.protein),
              dailyTarget: _dailyProtein,
              barColor: AppColors.greenMid,
            ),
            const SizedBox(height: 12),
            _MacroBarRow(
              label: 'Karbohidrat',
              unit: 'g',
              value: _perServingValue(nutrition.carbs),
              dailyTarget: _dailyCarbs,
              barColor: AppColors.green,
            ),
            const SizedBox(height: 12),
            _MacroBarRow(
              label: 'Lemak',
              unit: 'g',
              value: _perServingValue(nutrition.fat),
              dailyTarget: _dailyFat,
              barColor: AppColors.warn,
            ),
            const SizedBox(height: 10),
            Text(
              'Persentase dihitung dari kebutuhan gizi harian (2.150 kkal).',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _MacroBarRow extends StatelessWidget {
  const _MacroBarRow({
    required this.label,
    required this.unit,
    required this.value,
    required this.dailyTarget,
    required this.barColor,
  });

  final String label;
  final String unit;
  final double? value;
  final double dailyTarget;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final val = value;
    final ratio = val == null ? 0.0 : (val / dailyTarget).clamp(0.0, 1.0);
    final percentText = val == null
        ? ''
        : ' (${((val / dailyTarget) * 100).round()}% AKG)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              val == null
                  ? 'Belum tersedia'
                  : unit == 'kkal'
                  ? '${val.round()} $unit$percentText'
                  : '${formatDecimalId(val, decimals: 1)} $unit$percentText',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: val == null ? FontWeight.w500 : FontWeight.w700,
                color: val == null ? AppColors.muted : AppColors.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: ratio),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (context, animatedRatio, _) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: animatedRatio,
                minHeight: 7,
                backgroundColor: AppColors.canvas,
                color: barColor,
              ),
            );
          },
        ),
      ],
    );
  }
}
