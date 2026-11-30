import 'package:flutter/material.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

import '../data/recipe_models.dart';

/// Pengatur jumlah porsi interaktif (1–10 porsi) dengan tombol +/-, lompatan cepat,
/// animasi angka `AnimatedSwitcher`, serta estimasi harga belanja total dan per porsi.
class PortionScalerBar extends StatelessWidget {
  const PortionScalerBar({
    super.key,
    required this.servings,
    required this.changing,
    required this.onChanged,
    this.cost,
  });

  final int servings;
  final int? cost;
  final bool changing;
  final ValueChanged<int> onChanged;

  static const _quickServings = [1, 2, 4, 6];

  @override
  Widget build(BuildContext context) {
    final perServingCost =
        (cost != null && servings > 0) ? (cost! / servings).round() : null;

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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Takaran Porsi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      cost != null
                          ? '${formatRupiah(cost!)} total • ${formatRupiah(perServingCost!)}/porsi'
                          : 'Estimasi harga belum tersedia',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: cost != null
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: cost != null ? AppColors.green : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Kurangi porsi',
                      onPressed: (!changing && servings > 1)
                          ? () => onChanged(servings - 1)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                      visualDensity: VisualDensity.compact,
                    ),
                    SizedBox(
                      width: 68,
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          transitionBuilder: (child, anim) =>
                              ScaleTransition(scale: anim, child: child),
                          child: Text(
                            '$servings porsi',
                            key: ValueKey<int>(servings),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tambah porsi',
                      onPressed: (!changing && servings < 10)
                          ? () => onChanged(servings + 1)
                          : null,
                      icon: const Icon(Icons.add_rounded),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Pilih cepat:',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              for (final preset in _quickServings)
                ChoiceChip(
                  label: Text('$preset org'),
                  selected: servings == preset,
                  selectedColor: AppColors.green,
                  backgroundColor: AppColors.canvas,
                  visualDensity: VisualDensity.compact,
                  side: BorderSide(
                    color: servings == preset
                        ? AppColors.green
                        : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: servings == preset ? Colors.white : AppColors.ink,
                  ),
                  onSelected: changing ? null : (_) => onChanged(preset),
                ),
            ],
          ),
          if (changing) ...[
            const SizedBox(height: 10),
            const ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(3)),
              child: LinearProgressIndicator(minHeight: 3),
            ),
          ],
        ],
      ),
    );
  }
}
