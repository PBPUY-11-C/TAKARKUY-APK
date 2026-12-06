import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/pantry_models.dart';

/// Modal "Filter Kedaluwarsa" (opsional, juga dapat memilih cepat lewat filter pill horizontal).
/// Mengembalikan [StockFilter] yang dipilih, atau null jika dibatalkan.
Future<StockFilter?> showExpiryFilterSheet(
  BuildContext context, {
  required StockFilter currentFilter,
  required int Function(StockFilter filter) countFor,
}) {
  return showModalBottomSheet<StockFilter>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    constraints: const BoxConstraints(maxWidth: 720),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      var selected = currentFilter;
      var showNotes = false;

      return StatefulBuilder(
        builder: (context, setModalState) {
          final count = countFor(selected);

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Filter Kedaluwarsa',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close, color: AppColors.ink),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Perkiraan kedaluwarsa mengikuti lokasi simpan dan tanggal belanja (WIB).',
                  style: TextStyle(fontSize: 14, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                TakarCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final f in StockFilter.values)
                            ChoiceChip(
                              label: Text(
                                '${f.label} (${countFor(f)})',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.green,
                                ),
                              ),
                              selected: selected == f,
                              onSelected: (_) =>
                                  setModalState(() => selected = f),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        count == 0
                            ? _emptyMessage(selected)
                            : '$count bahan ditemukan pada filter ini.',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () =>
                              setModalState(() => showNotes = !showNotes),
                          icon: Icon(
                            showNotes
                                ? Icons.keyboard_arrow_up
                                : Icons.info_outline,
                            size: 18,
                          ),
                          label: const Text('Catatan penyimpanan'),
                        ),
                      ),
                      if (showNotes)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            '• Kulkas menjaga kesegaran sayur, buah, dan protein lebih lama.\n'
                            '• Freezer cocok untuk daging dan bahan beku jangka panjang.\n'
                            '• Suhu ruang cocok untuk bahan kering, beras, dan bumbu.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(
                    sheetContext,
                    count == 0 ? StockFilter.all : selected,
                  ),
                  child: Text(
                    count == 0 || selected == StockFilter.all
                        ? 'Lihat semua stok'
                        : 'Terapkan filter',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(sheetContext, StockFilter.all),
                  child: const Text('Reset filter'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

String _emptyMessage(StockFilter filter) => switch (filter) {
  StockFilter.all => 'Belum ada bahan di stok pantry.',
  StockFilter.expiringSoon => 'Tidak ada bahan yang segera habis.',
  StockFilter.expired => 'Tidak ada bahan yang sudah kedaluwarsa.',
  StockFilter.noDate => 'Tidak ada bahan tanpa tanggal kedaluwarsa.',
};
