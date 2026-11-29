import 'package:flutter/material.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

import '../data/recipe_models.dart';

/// Kartu visualisasi 4 makro gizi (Kalori, Protein, Karbohidrat, Lemak) dengan
/// toggle tampilan Per Porsi vs Total, serta bar progres beranimasi `TweenAnimationBuilder`.
class RecipeNutritionPanel extends StatefulWidget {
  const RecipeNutritionPanel({
    super.key,
    required this.nutrition,
    required this.servings,
  });

  final RecipeNutrition nutrition;
  final int servings;

  @override
  State<RecipeNutritionPanel> createState() => _RecipeNutritionPanelState();
}

class _RecipeNutritionPanelState extends State<RecipeNutritionPanel> {
  bool _perServing = true;

  // Acuan Angka Kecukupan Gizi (AKG) harian dewasa rata-rata Indonesia.
  static const _dailyCalories = 2150.0;
  static const _dailyProtein = 60.0;
  static const _dailyCarbs = 325.0;
  static const _dailyFat = 67.0;

  double? _displayValue(double? total) {
    if (total == null) return null;
    final divisor = _perServing && widget.servings > 0 ? widget.servings : 1;
    return total / divisor;
  }

  @override
  Widget build(BuildContext context) {
    final nutrition = widget.nutrition;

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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Estimasi Kandungan Gizi',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: WidgetStatePropertyAll(
                    Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                segments: [
                  const ButtonSegment<bool>(
                    value: true,
                    label: Text('Per porsi'),
                  ),
                  ButtonSegment<bool>(
                    value: false,
                    label: Text('Total (${widget.servings})'),
                  ),
                ],
                selected: {_perServing},
                onSelectionChanged: (selection) {
                  setState(() => _perServing = selection.first);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!nutrition.hasAnyData)
            const Text(
              'Data gizi bahan untuk resep ini belum lengkap.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            )
          else ...[
            _MacroBarRow(
              label: 'Energi',
              unit: 'kkal',
              value: _displayValue(nutrition.calories),
              dailyTarget: _dailyCalories,
              barColor: AppColors.green,
            ),
            const SizedBox(height: 12),
            _MacroBarRow(
              label: 'Protein',
              unit: 'g',
              value: _displayValue(nutrition.protein),
              dailyTarget: _dailyProtein,
              barColor: AppColors.greenMid,
            ),
            const SizedBox(height: 12),
            _MacroBarRow(
              label: 'Karbohidrat',
              unit: 'g',
              value: _displayValue(nutrition.carbs),
              dailyTarget: _dailyCarbs,
              barColor: AppColors.green,
            ),
            const SizedBox(height: 12),
            _MacroBarRow(
              label: 'Lemak',
              unit: 'g',
              value: _displayValue(nutrition.fat),
              dailyTarget: _dailyFat,
              barColor: AppColors.warn,
            ),
            const SizedBox(height: 10),
            const Text(
              'Persentase dibandingkan terhadap acuan kebutuhan gizi harian (2.150 kkal).',
              style: TextStyle(fontSize: 11.5, color: AppColors.muted),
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
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              val == null
                  ? 'Belum tersedia'
                  : '${val.toStringAsFixed(1)} $unit$percentText',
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
