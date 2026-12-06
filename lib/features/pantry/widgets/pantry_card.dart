import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

/// Kartu stok gaya order-card sesuai `DESIGN_SYSTEM.md`:
/// ikon lokasi simpan kiri, nama + kategori/lokasi tengah, `StatusPill` kanan atas,
/// divider halus, jumlah + satuan kiri bawah, tombol pill `Riwayat` & `Ubah` kanan bawah.
class PantryCard extends StatelessWidget {
  const PantryCard({
    super.key,
    required this.name,
    required this.quantity,
    required this.expiry,
    required this.category,
    required this.location,
    required this.expiryDate,
    this.expiryTone = StatusPillTone.neutral,
    this.expanded = false,
    this.onToggle,
    required this.onEdit,
    this.onMovements,
  });

  final String name;
  final String quantity;
  final String expiry;
  final String category;
  final String location;
  final String expiryDate;
  final StatusPillTone expiryTone;
  final bool expanded;
  final VoidCallback? onToggle;
  final VoidCallback onEdit;
  final VoidCallback? onMovements;

  IconData _locationIcon() {
    final normalized = location.toLowerCase();
    if (normalized.contains('freezer')) return Icons.ac_unit_outlined;
    if (normalized.contains('kulkas') || normalized.contains('chiller')) {
      return Icons.kitchen_outlined;
    }
    return Icons.inventory_2_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final metaParts = [
      if (category.trim().isNotEmpty) category.trim(),
      if (location.trim().isNotEmpty) location.trim(),
    ];

    return TakarCard(
      onTap: onToggle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _locationIcon(),
                  color: AppColors.green,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    if (metaParts.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        metaParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 2,
                child: Align(
                  alignment: Alignment.topRight,
                  child: StatusPill(label: expiry, tone: expiryTone),
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.event_outlined,
                            size: 16,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Perkiraan kedaluwarsa: $expiryDate',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.border),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  quantity,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (onMovements != null) ...[
                OutlinedButton(
                  onPressed: onMovements,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text(
                    'Riwayat',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              FilledButton(
                onPressed: onEdit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: const Text(
                  'Ubah',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
