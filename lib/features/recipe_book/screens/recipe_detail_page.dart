import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';

import '../data/recipe_models.dart';
import '../data/recipe_repository.dart';
import '../providers/recipe_detail_provider.dart';

/// Halaman/panel Detail Resep (`GET /api/recipes/{code}/`).
/// Saat `embedded == true`, dirender sebagai panel kanan pada tampilan Tablet tanpa AppBar penuh.
class RecipeDetailPage extends StatelessWidget {
  const RecipeDetailPage({
    super.key,
    required this.recipeCode,
    this.embedded = false,
    this.onFavoriteChanged,
  });

  final String recipeCode;
  final bool embedded;
  final void Function(String code, bool favorite, String name)?
      onFavoriteChanged;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => RecipeDetailProvider(
        RecipeRepository(context.read<ApiClient?>() ?? ApiClient()),
        recipeCode: recipeCode,
        onFavoriteChanged: onFavoriteChanged,
      )..load(),
      child: _RecipeDetailView(embedded: embedded),
    );
  }
}

class _RecipeDetailView extends StatelessWidget {
  const _RecipeDetailView({required this.embedded});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeDetailProvider>();
    final actionError = provider.actionError;
    if (actionError != null) {
      provider.clearActionError();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) showAppSnackBar(context, actionError, error: true);
      });
    }

    final detail = provider.detail;
    final content = AsyncStateView(
      loading: provider.loading,
      hasData: detail != null,
      error: provider.error,
      onRetry: provider.load,
      empty: detail == null,
      emptyMessage: 'Detail resep tidak ditemukan.',
      builder: (context) => _DetailBody(detail: detail!, provider: provider),
    );

    if (embedded) {
      return ColoredBox(color: AppColors.canvas, child: content);
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text(detail?.name ?? 'Detail Resep'),
        actions: [
          if (detail != null)
            IconButton(
              tooltip: detail.favorite
                  ? 'Hapus dari favorit'
                  : 'Simpan ke favorit',
              onPressed: () => provider.toggleFavorite(),
              icon: Icon(
                detail.favorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: detail.favorite ? AppColors.lime : Colors.white,
              ),
            ),
        ],
      ),
      body: content,
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail, required this.provider});

  final RecipeDetail detail;
  final RecipeDetailProvider provider;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (provider.offline)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.warnSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.wifi_off_rounded, size: 18, color: AppColors.warn),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Mode offline: menampilkan detail resep terakhir yang tersimpan.',
                    style: TextStyle(
                      color: AppColors.warn,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                detail.name,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: detail.favorite
                  ? 'Hapus dari favorit'
                  : 'Simpan ke favorit',
              onPressed: () => provider.toggleFavorite(),
              icon: Icon(
                detail.favorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: detail.favorite ? AppColors.danger : AppColors.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              label: Text(detail.mealLabel),
              backgroundColor: AppColors.soft,
              side: BorderSide.none,
            ),
            Chip(
              label: Text('${detail.servings} porsi'),
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.border),
            ),
            Chip(
              label: Text(
                detail.cost != null
                    ? formatRupiah(detail.cost!)
                    : 'Harga belum tersedia',
              ),
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.border),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Bahan (${detail.ingredients.length})',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        for (final item in detail.ingredients)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    style: const TextStyle(color: AppColors.ink),
                  ),
                ),
                Text(
                  '${formatGrams(item.grams)} g',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.green,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        Text(
          'Panduan Memasak',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (detail.steps.isEmpty)
          const Text(
            'Panduan langkah memasak belum tersedia untuk resep ini.',
            style: TextStyle(color: AppColors.muted),
          )
        else
          for (var i = 0; i < detail.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                '${i + 1}. ${detail.steps[i]}',
                style: const TextStyle(color: AppColors.ink, height: 1.45),
              ),
            ),
      ],
    );
  }
}
