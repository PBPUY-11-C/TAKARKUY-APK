import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/plan_models.dart';
import '../planner_format.dart';

/// Kartu satu rencana bergaya order-card: ikon, judul, status, lalu Total vs Budget dan tombol aksi.
class PlanCard extends StatelessWidget {
  const PlanCard({super.key, required this.plan, this.onTap, this.onSave, this.selected = false});

  final PlanSummary plan;
  final VoidCallback? onTap;

  /// Tombol "Simpan" hanya tampil untuk draft bila callback ini diisi.
  final VoidCallback? onSave;
  final bool selected;

  ButtonStyle get _detailStyle => FilledButton.styleFrom(
    backgroundColor: AppColors.green,
    foregroundColor: AppColors.surface,
    minimumSize: const Size(0, 36),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.compact,
    shape: const StadiumBorder(),
    elevation: 0,
    textStyle: const TextStyle(fontFamily: AppTheme.fontFamily, 
      fontSize: 13,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
    ),
  );

  ButtonStyle get _saveStyle => OutlinedButton.styleFrom(
    backgroundColor: AppColors.surface,
    foregroundColor: AppColors.ink,
    side: BorderSide(color: AppColors.border),
    minimumSize: const Size(0, 36),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.compact,
    shape: const StadiumBorder(),
    textStyle: const TextStyle(fontFamily: AppTheme.fontFamily, 
      fontSize: 13,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final draft = plan.isDraft;
    final over = plan.total > plan.budget;
    return TakarCard(
      onTap: onTap,
      color: selected ? AppColors.soft : AppColors.surface,
      borderColor: selected ? AppColors.green : AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: draft ? AppColors.warnSoft : AppColors.soft,
                  borderRadius: BorderRadius.circular(AppRadius.inset),
                ),
                child: Icon(
                  draft ? Icons.edit_calendar_outlined : Icons.event_available_outlined,
                  color: draft ? AppColors.warn : AppColors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plan.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text('Mulai ${formatShortDate(plan.startsOn)}',
                        style: TextStyle(fontSize: 13, color: AppColors.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: draft ? 'Draft' : 'Tersimpan',
                tone: draft ? StatusPillTone.warn : StatusPillTone.safe,
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.border),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Belanja', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                    Wrap(
                      spacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        Text(formatRupiah(plan.total),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: over ? AppColors.danger : AppColors.ink,
                            )),
                        Text('/ ${formatRupiah(plan.budget)}',
                            style: TextStyle(fontSize: 13, color: AppColors.muted)),
                      ],
                    ),
                    if (over)
                      Text('Melebihi Budget',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.danger)),
                  ],
                ),
              ),
              if (draft && onSave != null) ...[
                OutlinedButton(
                  style: _saveStyle,
                  onPressed: onSave,
                  child: const Text('Simpan'),
                ),
                const SizedBox(width: 8),
              ],
              FilledButton(
                style: _detailStyle,
                onPressed: onTap,
                child: const Text('Detail'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
