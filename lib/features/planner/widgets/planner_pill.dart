import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';

/// Pill pilihan Planner: aktif hijau tua bertulisan putih, atau lime bertulisan hijau bila `lime`.
class PlannerPill extends StatelessWidget {
  const PlannerPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.lime = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final bool lime;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      selectedColor: lime ? AppColors.lime : AppColors.green,
      backgroundColor: AppColors.surface,
      side: BorderSide(color: selected ? Colors.transparent : AppColors.border),
      shape: const StadiumBorder(),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: !selected
            ? AppColors.ink
            : lime
                ? AppColors.green
                : AppColors.surface,
      ),
      onSelected: (_) => onSelected(),
    );
  }
}
