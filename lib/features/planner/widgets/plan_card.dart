import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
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

  static final _compact = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 18)),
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
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text('Mulai ${formatShortDate(plan.startsOn)}',
                        style: const TextStyle(fontSize: 13, color: AppColors.muted)),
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
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.border),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Belanja', style: TextStyle(fontSize: 12, color: AppColors.muted)),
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
                            style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                      ],
                    ),
                    if (over)
                      const Text('Melebihi budget',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.danger)),
                  ],
                ),
              ),
              if (draft && onSave != null) ...[
                OutlinedButton(style: _compact, onPressed: onSave, child: const Text('Simpan')),
                const SizedBox(width: 8),
              ],
              FilledButton(style: _compact, onPressed: onTap, child: const Text('Detail')),
            ],
          ),
        ],
      ),
    );
  }
}
