import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';

import '../data/recipe_models.dart';
import '../data/recipe_repository.dart';
import '../providers/recipe_detail_provider.dart';
import '../widgets/cook_tracker_sheet.dart';
import '../widgets/personal_note_card.dart';
import '../widgets/portion_scaler_bar.dart';
import '../widgets/recipe_nutrition_panel.dart';
import 'cooking_mode_page.dart';

/// Halaman/panel Detail Resep (`GET /api/recipes/{code}/`).
/// Saat `embedded == true`, tampil sebagai panel kanan pada layar Tablet tanpa AppBar penuh.
class RecipeDetailPage extends StatelessWidget {
  const RecipeDetailPage({
    super.key,
    required this.recipeCode,
    this.embedded = false,
    this.onFavoriteChanged,
    this.onStartCookingMode,
    this.onOpenCookTracker,
  });

  final String recipeCode;
  final bool embedded;
  final void Function(String code, bool favorite, String name)?
      onFavoriteChanged;
  final ValueChanged<RecipeDetail>? onStartCookingMode;
  final ValueChanged<RecipeDetail>? onOpenCookTracker;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => RecipeDetailProvider(
        RecipeRepository(context.read<ApiClient?>() ?? ApiClient()),
        recipeCode: recipeCode,
        onFavoriteChanged: onFavoriteChanged,
      )..load(),
      child: _RecipeDetailView(
        embedded: embedded,
        onStartCookingMode: onStartCookingMode,
        onOpenCookTracker: onOpenCookTracker,
      ),
    );
  }
}

class _RecipeDetailView extends StatelessWidget {
  const _RecipeDetailView({
    required this.embedded,
    this.onStartCookingMode,
    this.onOpenCookTracker,
  });

  final bool embedded;
  final ValueChanged<RecipeDetail>? onStartCookingMode;
  final ValueChanged<RecipeDetail>? onOpenCookTracker;

  void _handleDeleteNote(
    BuildContext context,
    RecipeDetailProvider provider,
  ) {
    provider.deleteNoteWithUndo();
    showAppSnackBar(
      context,
      'Catatan pribadi dihapus.',
      actionLabel: 'Batal',
      onAction: provider.undoDeleteNote,
    );
  }

  Future<void> _openCookTrackerFlow(
    BuildContext context,
    RecipeDetailProvider provider,
    RecipeDetail detail,
  ) async {
    if (onOpenCookTracker != null) {
      onOpenCookTracker!(detail);
      return;
    }
    final result = await showCookTrackerSheet(context, detail: detail);
    if (result == null || !context.mounted) return;
    showAppSnackBar(
      context,
      'Berhasil mencatat Sudah Masak untuk ${result.name}!',
    );
    await provider.load(servings: detail.servings);
  }

  Future<void> _openCookingModeFlow(
    BuildContext context,
    RecipeDetailProvider provider,
    RecipeDetail detail,
  ) async {
    if (onStartCookingMode != null) {
      onStartCookingMode!(detail);
      return;
    }
    var proceedToTracker = false;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => CookingModePage(
          detail: detail,
          onFinishToCookTracker: () => proceedToTracker = true,
        ),
      ),
    );
    if (proceedToTracker && context.mounted) {
      await _openCookTrackerFlow(context, provider, detail);
    }
  }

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
    final asyncBody = AsyncStateView(
      loading: provider.loading,
      hasData: detail != null,
      error: provider.error,
      onRetry: provider.load,
      empty: detail == null,
      emptyMessage: 'Detail resep tidak ditemukan.',
      builder: (context) {
        final data = detail!;
        return Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: AppColors.green,
                onRefresh: () => provider.load(servings: data.servings),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                  children: [
                    if (provider.offline)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warnSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.wifi_off_rounded,
                              size: 18,
                              color: AppColors.warn,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Mode offline: takaran dihitung proporsional dari data tersimpan.',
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
                    _HeroHeaderCard(
                      detail: data,
                      showInlineFavorite: embedded,
                      onToggleFavorite: provider.toggleFavorite,
                    ),
                    const SizedBox(height: 14),
                    PortionScalerBar(
                      servings: data.servings,
                      cost: data.cost,
                      changing: provider.changingServings,
                      onChanged: provider.updateServings,
                    ),
                    const SizedBox(height: 14),
                    _IngredientsCard(detail: data),
                    const SizedBox(height: 14),
                    RecipeNutritionPanel(
                      nutrition: data.nutrition,
                      servings: data.servings,
                    ),
                    const SizedBox(height: 14),
                    PersonalNoteCard(
                      recipeCode: data.recipeCode,
                      note: data.note,
                      saving: provider.savingNote,
                      onSave: (content) async {
                        final ok = await provider.saveNote(content);
                        if (ok && context.mounted) {
                          showAppSnackBar(context, 'Catatan pribadi tersimpan.');
                        }
                        return ok;
                      },
                      onDeleteWithUndo: () =>
                          _handleDeleteNote(context, provider),
                    ),
                    const SizedBox(height: 14),
                    _CookingStepsCard(detail: data),
                  ],
                ),
              ),
            ),
            _BottomActionBar(
              detail: data,
              onStartCookingMode: (d) =>
                  _openCookingModeFlow(context, provider, d),
              onOpenCookTracker: (d) =>
                  _openCookTrackerFlow(context, provider, d),
            ),
          ],
        );
      },
    );

    if (embedded) {
      return ColoredBox(color: AppColors.canvas, child: asyncBody);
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
              onPressed: provider.toggleFavorite,
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  detail.favorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  key: ValueKey<bool>(detail.favorite),
                  color: detail.favorite ? AppColors.lime : Colors.white,
                ),
              ),
            ),
        ],
      ),
      body: asyncBody,
    );
  }
}

class _HeroHeaderCard extends StatelessWidget {
  const _HeroHeaderCard({
    required this.detail,
    required this.showInlineFavorite,
    required this.onToggleFavorite,
  });

  final RecipeDetail detail;
  final bool showInlineFavorite;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final photo = detail.photo;
    final hasPhoto = photo != null && photo.imageUrl.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasPhoto)
            SizedBox(
              height: 170,
              width: double.infinity,
              child: Image.network(
                photo.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.soft,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.restaurant_menu_rounded,
                    size: 42,
                    color: AppColors.green,
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        detail.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (showInlineFavorite)
                      IconButton(
                        tooltip: detail.favorite
                            ? 'Hapus dari favorit'
                            : 'Simpan ke favorit',
                        onPressed: onToggleFavorite,
                        icon: Icon(
                          detail.favorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: detail.favorite
                              ? AppColors.danger
                              : AppColors.muted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _StatusPill(
                      icon: Icons.wb_sunny_outlined,
                      label: detail.mealLabel,
                      background: AppColors.soft,
                      foreground: AppColors.green,
                    ),
                    _StatusPill(
                      icon: detail.complete
                          ? Icons.check_circle_outline_rounded
                          : Icons.shopping_basket_outlined,
                      label: detail.complete
                          ? 'Stok Pantry lengkap'
                          : '${detail.missingIngredientCount} bahan perlu dilengkapi',
                      background: detail.complete
                          ? AppColors.soft
                          : AppColors.warnSoft,
                      foreground: detail.complete
                          ? AppColors.green
                          : AppColors.warn,
                    ),
                  ],
                ),
                if (hasPhoto &&
                    (photo.creator != null || photo.licenseName != null)) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Foto: ${photo.creator ?? 'Kontributor'}'
                    '${photo.licenseName != null ? ' (${photo.licenseName})' : ''}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IngredientsCard extends StatelessWidget {
  const _IngredientsCard({required this.detail});

  final RecipeDetail detail;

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
          Text(
            'Bahan-Bahan (${detail.ingredients.length})',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < detail.ingredients.length; i++) ...[
            if (i > 0) const Divider(height: 16, color: AppColors.border),
            _IngredientRow(item: detail.ingredients[i]),
          ],
        ],
      ),
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({required this.item});

  final RecipeIngredient item;

  @override
  Widget build(BuildContext context) {
    final statusText = item.optional
        ? 'Opsional'
        : !item.tracked
        ? (item.commonStaple ? 'Bumbu dapur pokok' : 'Tidak dilacak')
        : item.hasShortage
        ? 'Kurang ${formatGrams(item.missingGrams)} g di Pantry'
        : 'Tersedia di Pantry';

    final statusColor = item.hasShortage
        ? AppColors.warn
        : (item.tracked ? AppColors.green : AppColors.muted);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                statusText,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '${formatGrams(item.grams)} g',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}

class _CookingStepsCard extends StatelessWidget {
  const _CookingStepsCard({required this.detail});

  final RecipeDetail detail;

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
          Text(
            'Langkah Memasak',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (detail.steps.isEmpty)
            const Text(
              'Panduan langkah memasak terverifikasi belum tersedia untuk resep ini.',
              style: TextStyle(color: AppColors.muted),
            )
          else
            for (var i = 0; i < detail.steps.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == detail.steps.length - 1 ? 0 : 12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.soft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: AppColors.green,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        detail.steps[i],
                        style: const TextStyle(
                          color: AppColors.ink,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _BottomActionBar extends StatelessWidget {
  const _BottomActionBar({
    required this.detail,
    this.onStartCookingMode,
    this.onOpenCookTracker,
  });

  final RecipeDetail detail;
  final ValueChanged<RecipeDetail>? onStartCookingMode;
  final ValueChanged<RecipeDetail>? onOpenCookTracker;

  @override
  Widget build(BuildContext context) {
    final canCookMode = detail.steps.isNotEmpty;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: canCookMode
                    ? () {
                        if (onStartCookingMode != null) {
                          onStartCookingMode!(detail);
                        } else {
                          showAppSnackBar(
                            context,
                            'Mode memasak disiapkan pada tahap berikutnya.',
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.timer_outlined, size: 18),
                label: const Text(
                  'Mode Masak',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: () {
                  if (onOpenCookTracker != null) {
                    onOpenCookTracker!(detail);
                  } else {
                    showAppSnackBar(
                      context,
                      'Pencatatan Sudah Masak disiapkan pada tahap berikutnya.',
                    );
                  }
                },
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: const Text(
                  'Sudah Masak',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
