import 'package:flutter/material.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

import '../data/recipe_models.dart';

/// Lembar bawah Riwayat "Sudah Masak" (`GET /api/recipes/history/`).
class CookingHistorySheet extends StatelessWidget {
  const CookingHistorySheet({
    super.key,
    required this.history,
    required this.loading,
    required this.onRefresh,
    required this.onSelectRecipe,
    this.onLoadMore,
    this.loadingMore = false,
  });

  final CookingHistoryPage? history;
  final bool loading;
  final VoidCallback onRefresh;
  final ValueChanged<String> onSelectRecipe;

  /// Memuat halaman riwayat berikutnya; tombol tampil hanya selama `hasNext`.
  final VoidCallback? onLoadMore;
  final bool loadingMore;

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${months[local.month - 1]} ${local.year} • $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final data = history;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Riwayat Sudah Masak',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Segarkan riwayat',
                    onPressed: loading ? null : onRefresh,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department_outlined,
                      color: AppColors.green,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        data == null
                            ? 'Memuat ringkasan masak mingguan...'
                            : '${data.weekCount} kali masak dalam 7 hari terakhir (total ${data.count} catatan).',
                        style: const TextStyle(
                          color: AppColors.green,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: loading && data == null
                    ? const Center(child: CircularProgressIndicator())
                    : (data == null || data.results.isEmpty)
                    ? const Center(
                        child: Text(
                          'Belum ada masakan yang dicatat.\nBuka resep lalu tekan "Sudah Masak" selesai memasak.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount:
                            data.results.length +
                            (data.hasNext && onLoadMore != null ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          if (index >= data.results.length) {
                            return Center(
                              child: loadingMore
                                  ? const CircularProgressIndicator()
                                  : OutlinedButton.icon(
                                      onPressed: onLoadMore,
                                      icon: const Icon(
                                        Icons.expand_more_rounded,
                                      ),
                                      label: const Text('Muat lebih banyak'),
                                    ),
                            );
                          }
                          final item = data.results[index];
                          final pantryNames = item.usedIngredients
                              .map((used) => used.name)
                              .where((name) => name.isNotEmpty)
                              .join(', ');
                          final externalCount = item.externalIngredients.length;
                          return Material(
                            color: AppColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: ListTile(
                              onTap: item.recipeCode == null
                                  ? null
                                  : () => onSelectRecipe(item.recipeCode!),
                              title: Text(
                                item.recipeName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '${_formatDate(item.cookedAt)} • ${item.servings} porsi\n'
                                  '${pantryNames.isEmpty ? 'Tanpa stok Pantry' : 'Pantry: $pantryNames'} • $externalCount bahan luar Pantry',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                              isThreeLine: true,
                              trailing: item.recipeCode != null
                                  ? const Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppColors.green,
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
