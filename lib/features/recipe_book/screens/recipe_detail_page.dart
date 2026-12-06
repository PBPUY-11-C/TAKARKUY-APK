import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';

import '../data/recipe_models.dart';
import '../data/recipe_repository.dart';
import '../providers/recipe_detail_provider.dart';
import '../widgets/cook_tracker_sheet.dart';
import '../widgets/recipe_nutrition_panel.dart';
import '../widgets/recipe_visual.dart';
import 'cooking_mode_page.dart';

/// Halaman/panel Detail Resep (`GET /api/recipes/{code}/`).
/// Saat `embedded == true`, tampil sebagai panel kanan pada layar Tablet tanpa tombol Kembali.
class RecipeDetailPage extends StatelessWidget {
  const RecipeDetailPage({
    super.key,
    required this.recipeCode,
    this.embedded = false,
    this.onFavoriteChanged,
    this.onStartCookingMode,
    this.onOpenCookTracker,
    this.onCooked,
  });

  final String recipeCode;
  final bool embedded;
  final void Function(String code, bool favorite, String name)?
  onFavoriteChanged;
  final ValueChanged<RecipeDetail>? onStartCookingMode;
  final ValueChanged<RecipeDetail>? onOpenCookTracker;

  /// Dipanggil setelah "Sudah Masak" tercatat (mis. agar daftar memuat ulang riwayat).
  final VoidCallback? onCooked;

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
        onCooked: onCooked,
      ),
    );
  }
}

class _RecipeDetailView extends StatelessWidget {
  const _RecipeDetailView({
    required this.embedded,
    this.onStartCookingMode,
    this.onOpenCookTracker,
    this.onCooked,
  });

  final bool embedded;
  final ValueChanged<RecipeDetail>? onStartCookingMode;
  final ValueChanged<RecipeDetail>? onOpenCookTracker;
  final VoidCallback? onCooked;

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
    onCooked?.call();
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
                  padding: EdgeInsets.zero,
                  children: [
                    _Hero(
                      detail: data,
                      showBack: !embedded && Navigator.canPop(context),
                      onToggleFavorite: provider.toggleFavorite,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      child: _DetailBody(detail: data, provider: provider),
                    ),
                  ],
                ),
              ),
            ),
            _BottomActionBar(
              cost: data.cost,
              onStartCookingMode: data.steps.isEmpty
                  ? null
                  : () => _openCookingModeFlow(context, provider, data),
              onOpenCookTracker: () =>
                  _openCookTrackerFlow(context, provider, data),
            ),
          ],
        );
      },
    );

    if (embedded) {
      return ColoredBox(color: AppColors.surface, child: asyncBody);
    }
    return Scaffold(
      backgroundColor: AppColors.surface,
      // Header biasa hanya saat memuat/gagal; setelah ada data, tombol Kembali ada di atas foto.
      appBar: detail == null ? AppBar(title: const Text('Detail Resep')) : null,
      body: asyncBody,
    );
  }
}

/// Foto hero penuh dengan tombol bulat mengambang dan lekuk lembar putih di bawahnya.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.detail,
    required this.showBack,
    required this.onToggleFavorite,
  });

  final RecipeDetail detail;
  final bool showBack;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 280,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Hero(
            tag: 'recipe-photo-${detail.recipeCode}',
            child: RecipeVisual(
              recipeName: detail.name,
              mealType: detail.mealType,
              apiPhoto: detail.photo,
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    if (showBack)
                      _RoundButton(
                        label: 'Kembali',
                        icon: Icons.arrow_back_rounded,
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    const Spacer(),
                    _FavoritePop(
                      favorite: detail.favorite,
                      onPressed: onToggleFavorite,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: -1,
            child: SizedBox(
              height: 28,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol Favorit ♥ dengan micro-pop (membesar lalu kembali) + getar ringan saat diketuk.
class _FavoritePop extends StatefulWidget {
  const _FavoritePop({required this.favorite, required this.onPressed});

  final bool favorite;
  final VoidCallback onPressed;

  @override
  State<_FavoritePop> createState() => _FavoritePopState();
}

class _FavoritePopState extends State<_FavoritePop> {
  bool _popped = false;

  void _tap() {
    HapticFeedback.lightImpact();
    // Gerakan dikurangi: tanpa pop sama sekali.
    if (!TakarMotion.reduced(context)) setState(() => _popped = true);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _popped ? 1.2 : 1,
      duration: TakarMotion.of(context, TakarMotion.press),
      curve: TakarMotion.curve,
      onEnd: () {
        if (_popped && mounted) setState(() => _popped = false);
      },
      child: _RoundButton(
        label: widget.favorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
        icon: widget.favorite
            ? Icons.favorite_rounded
            : Icons.favorite_border_rounded,
        onPressed: _tap,
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: IconButton(
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surface.withValues(alpha: 0.92),
          foregroundColor: AppColors.green,
          minimumSize: const Size(48, 48),
        ),
        icon: Icon(icon, semanticLabel: label),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail, required this.provider});

  final RecipeDetail detail;
  final RecipeDetailProvider provider;

  @override
  Widget build(BuildContext context) {
    final visual = resolveRecipeVisual(
      recipeName: detail.name,
      mealType: detail.mealType,
      apiPhoto: detail.photo,
    );
    final calories = detail.nutrition.calories;
    final missing = detail.missingIngredientCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (provider.offline)
          _Notice(
            icon: Icons.wifi_off_rounded,
            text: 'Mode offline: takaran dihitung proporsional dari data tersimpan.',
            background: AppColors.warnSoft,
            foreground: AppColors.warn,
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                detail.name,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 10),
            StatusPill(label: detail.mealLabel, tone: StatusPillTone.safe),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            detail.complete
                ? const StatusPill(
                    label: 'Semua bahan tersedia',
                    tone: StatusPillTone.safe,
                    icon: Icons.check_circle,
                  )
                : StatusPill(
                    label: 'butuh $missing bahan tambahan',
                    tone: StatusPillTone.warn,
                    icon: Icons.add_circle,
                  ),
            if (calories != null)
              StatusPill(
                label: '${calories.round()} kkal',
                tone: StatusPillTone.neutral,
                icon: Icons.local_fire_department_outlined,
              ),
          ],
        ),
        if (visual.creditLabel != null) ...[
          const SizedBox(height: 8),
          Text(
            visual.creditLabel!,
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
        if (detail.unknownExpiry) ...[
          const SizedBox(height: 12),
          _Notice(
            icon: Icons.info_outline_rounded,
            text: 'Sebagian stok yang dipakai belum punya tanggal kedaluwarsa. Cek kesegarannya sebelum memasak.',
            background: AppColors.unknownSoft,
            foreground: AppColors.unknown,
          ),
        ],
        const SizedBox(height: 18),
        Text(
          'Jumlah Porsi',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        _ServingsSelector(
          selected: detail.servings,
          changing: provider.changingServings,
          onSelected: provider.updateServings,
        ),
        const SizedBox(height: 16),
        RecipeNutritionPanel(
          nutrition: detail.nutrition,
          servings: detail.servings,
        ),
        const SizedBox(height: 16),
        _IngredientsAndSteps(detail: detail),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.text,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: foreground,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pill porsi 1–10; porsi aktif berlatar lime dengan teks hijau tua.
class _ServingsSelector extends StatelessWidget {
  const _ServingsSelector({
    required this.selected,
    required this.changing,
    required this.onSelected,
  });

  final int selected;
  final bool changing;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 10,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final servings = index + 1;
              final active = servings == selected;
              return Semantics(
                selected: active,
                button: true,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: changing || active ? null : () => onSelected(servings),
                  child: Ink(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: active ? AppColors.lime : AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: active ? AppColors.lime : AppColors.line,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '$servings Porsi',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: active
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: active ? AppColors.green : AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (changing) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(minHeight: 3),
        ],
      ],
    );
  }
}

/// Dua tab saja: Bahan | Langkah.
class _IngredientsAndSteps extends StatefulWidget {
  const _IngredientsAndSteps({required this.detail});

  final RecipeDetail detail;

  @override
  State<_IngredientsAndSteps> createState() => _IngredientsAndStepsState();
}

class _IngredientsAndStepsState extends State<_IngredientsAndSteps> {
  int _tab = 0;

  static const _labels = ['Bahan', 'Langkah'];

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              for (var i = 0; i < _labels.length; i++)
                Expanded(
                  child: Semantics(
                    selected: _tab == i,
                    button: true,
                    child: Material(
                      color: _tab == i ? AppColors.green : Colors.transparent,
                      shape: const StadiumBorder(),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => setState(() => _tab = i),
                        child: SizedBox(
                          height: 48,
                          child: Center(
                            child: Text(
                              _labels[i],
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _tab == i
                                    ? AppColors.surface
                                    : AppColors.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TakarAnimatedSwitcher(
          child: Column(
            key: ValueKey(_tab),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_tab == 0)
                for (var i = 0; i < detail.ingredients.length; i++) ...[
                  if (i > 0) Divider(height: 20, color: AppColors.border),
                  _IngredientRow(item: detail.ingredients[i]),
                ]
              else if (detail.steps.isEmpty)
                Text(
                  'Panduan langkah memasak terverifikasi belum tersedia untuk resep ini.',
                  style: TextStyle(color: AppColors.muted),
                )
              else
                for (var i = 0; i < detail.steps.length; i++)
                  _StepCard(number: i + 1, text: detail.steps[i]),
            ],
          ),
        ),
      ],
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

    final (icon, color) = item.hasShortage
        ? (Icons.add_circle, AppColors.warn)
        : item.tracked
        ? (Icons.check_circle, AppColors.green)
        : (Icons.circle_outlined, AppColors.muted);

    return Row(
      children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                statusText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '${formatGrams(item.grams)} g',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.green,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: AppColors.surface,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.ink,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bar bawah lengket: Estimasi Biaya di kiri, pill Mode Masak & Sudah Masak di kanan.
class _BottomActionBar extends StatelessWidget {
  const _BottomActionBar({
    required this.cost,
    required this.onStartCookingMode,
    required this.onOpenCookTracker,
  });

  final int? cost;
  final VoidCallback? onStartCookingMode;
  final VoidCallback onOpenCookTracker;

  @override
  Widget build(BuildContext context) {
    const compact = EdgeInsets.symmetric(horizontal: 12);
    const label = TextStyle(fontSize: 14, fontWeight: FontWeight.w700);
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        // Rasio 2:3:3 + FittedBox: tidak meluap di HP 360dp maupun teks diperbesar.
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Estimasi Biaya',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    Text(
                      cost == null ? 'Belum tersedia' : formatRupiah(cost!),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              flex: 3,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: compact,
                  textStyle: label,
                ),
                onPressed: onStartCookingMode,
                child: const FittedBox(child: Text('Mode Masak')),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              flex: 3,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: compact,
                  textStyle: label,
                ),
                onPressed: onOpenCookTracker,
                child: const FittedBox(child: Text('Sudah Masak')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
