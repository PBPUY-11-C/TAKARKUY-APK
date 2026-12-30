import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/features/planner/data/planner_repository.dart';

import '../data/recipe_models.dart';
import '../data/recipe_repository.dart';
import '../providers/recipe_detail_provider.dart';
import '../widgets/recipe_nutrition_panel.dart';
import '../widgets/recipe_visual.dart';

/// Halaman/panel Detail Resep (`GET /api/recipes/{code}/`).
/// Saat `embedded == true`, tampil sebagai panel kanan pada layar Tablet tanpa tombol Kembali.
/// Bila dibuka dari jadwal rencana (`mealSlotId != null`), menampilkan tombol "Sudah dimasak".
class RecipeDetailPage extends StatelessWidget {
  const RecipeDetailPage({
    super.key,
    required this.recipeCode,
    this.embedded = false,
    this.onFavoriteChanged,
    this.mealSlotId,
    this.initialCooked = false,
    this.canCook = false,
    this.canUndo = false,
  });

  final String recipeCode;
  final bool embedded;
  final void Function(String code, bool favorite, String name)?
  onFavoriteChanged;

  /// Konteks opsional saat dibuka dari jadwal rencana tersimpan.
  final int? mealSlotId;
  final bool initialCooked;
  final bool canCook;
  final bool canUndo;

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
        mealSlotId: mealSlotId,
        initialCooked: initialCooked,
        canCook: canCook,
        canUndo: canUndo,
      ),
    );
  }
}

class _RecipeDetailView extends StatefulWidget {
  const _RecipeDetailView({
    required this.embedded,
    this.mealSlotId,
    this.initialCooked = false,
    this.canCook = false,
    this.canUndo = false,
  });

  final bool embedded;
  final int? mealSlotId;
  final bool initialCooked;
  final bool canCook;
  final bool canUndo;

  @override
  State<_RecipeDetailView> createState() => _RecipeDetailViewState();
}

class _RecipeDetailViewState extends State<_RecipeDetailView> {
  late bool _cooked = widget.initialCooked;
  late bool _canCook = widget.canCook;
  late bool _canUndo = widget.canUndo;
  bool _cookingBusy = false;

  Future<void> _toggleCook(RecipeDetail data) async {
    final slotId = widget.mealSlotId;
    if (slotId == null || _cookingBusy) return;
    final repo = PlannerRepository(context.read<ApiClient?>() ?? ApiClient());
    setState(() => _cookingBusy = true);
    try {
      if (_cooked) {
        await repo.undoCookMeal(slotId);
        if (!mounted) return;
        setState(() {
          _cooked = false;
          _canCook = true;
          _canUndo = false;
        });
        showAppSnackBar(
          context,
          'Status masak dibatalkan, stok dikembalikan.',
          success: true,
        );
      } else {
        final result = await repo.cookMeal(
          slotId,
          recipeCode: data.recipeCode,
        );
        if (!mounted) return;
        setState(() {
          _cooked = true;
          _canCook = false;
          _canUndo = true;
        });
        final msg = result.shortNames.isEmpty
            ? 'Sudah dimasak! Stok dapur diperbarui.'
            : 'Sudah dimasak! Bahan kurang di pantry: ${result.shortNames.take(2).join(', ')}.';
        showAppSnackBar(
          context,
          msg,
          success: true,
          actionLabel: 'Urungkan',
          onAction: () => _toggleCook(data),
        );
      }
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _cookingBusy = false);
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
    final showCookAction =
        widget.mealSlotId != null && (_canCook || _canUndo || _cooked);

    final asyncBody = AsyncStateView(
      loading: provider.loading,
      hasData: detail != null,
      error: provider.error,
      onRetry: provider.load,
      empty: detail == null,
      emptyMessage: 'Resep nggak ditemukan.',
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
                      showBack: !widget.embedded && Navigator.canPop(context),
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
              showCookAction: showCookAction,
              cooked: _cooked,
              canUndo: _canUndo,
              cookingBusy: _cookingBusy,
              onToggleCook: () => _toggleCook(data),
            ),
          ],
        );
      },
    );

    if (widget.embedded) {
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
              photo: detail.photo,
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
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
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
        foregroundColor: widget.favorite ? AppColors.pinkText : AppColors.green,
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
    this.foregroundColor,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: IconButton(
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surface.withValues(alpha: 0.94),
          foregroundColor: foregroundColor ?? AppColors.green,
          minimumSize: const Size(48, 48),
        ),
        icon: Icon(icon, semanticLabel: label),
      ),
    );
  }
}

/// Baris atribusi kredit & lisensi foto resep (`Foto: <creator>, <license_name>`).
class _PhotoCreditCaption extends StatelessWidget {
  const _PhotoCreditCaption({required this.photo});

  final RecipePhoto photo;

  Future<void> _openLicense(BuildContext context) async {
    final raw = photo.licenseUrl?.trim() ?? '';
    final uri = Uri.tryParse(raw);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      return;
    }
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      if (context.mounted) {
        showAppSnackBar(context, 'Tautan lisensi tidak dapat dibuka.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = photo.attributionText;
    if (text == null) return const SizedBox.shrink();
    final hasLink = (photo.licenseUrl?.trim() ?? '').startsWith(
      RegExp(r'https?://'),
    );

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.photo_camera_outlined, size: 14, color: AppColors.muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
              decoration: hasLink ? TextDecoration.underline : null,
            ),
          ),
        ),
        if (hasLink) ...[
          const SizedBox(width: 4),
          Icon(Icons.open_in_new_rounded, size: 13, color: AppColors.muted),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: hasLink
          ? InkWell(
              onTap: () => _openLicense(context),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: row,
              ),
            )
          : row,
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail, required this.provider});

  final RecipeDetail detail;
  final RecipeDetailProvider provider;

  @override
  Widget build(BuildContext context) {
    final calories = detail.nutrition.calories;
    final missing = detail.missingIngredientCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (detail.photo?.attributionText != null)
          _PhotoCreditCaption(photo: detail.photo!),
        if (provider.offline)
          _Notice(
            icon: Icons.wifi_off_rounded,
            text:
                'Kamu lagi offline. Takaran dihitung dari data terakhir yang tersimpan.',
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
            StatusPill(label: detail.mealLabel, tone: StatusPillTone.pink),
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
                    label: 'Kurang $missing bahan',
                    tone: StatusPillTone.danger,
                    icon: Icons.cancel,
                  ),
            if (calories != null)
              StatusPill(
                // Gizi dari server untuk seluruh porsi.
                label:
                    '${(calories / math.max(1, detail.servings)).round()} kkal/porsi',
                tone: StatusPillTone.neutral,
                icon: Icons.local_fire_department_outlined,
              ),
          ],
        ),
        if (detail.unknownExpiry) ...[
          const SizedBox(height: 12),
          _Notice(
            icon: Icons.info_outline_rounded,
            text:
                'Sebagian stok yang dipakai belum punya tanggal kedaluwarsa. Cek kesegarannya sebelum memasak.',
            background: AppColors.unknownSoft,
            foreground: AppColors.unknown,
          ),
        ],
        const SizedBox(height: 18),
        _ServingsStepper(
          selected: detail.servings,
          changing: provider.changingServings,
          onSelected: provider.updateServings,
        ),
        const SizedBox(height: 16),
        _IngredientsAndSteps(detail: detail),
        const SizedBox(height: 16),
        RecipeNutritionPanel(
          nutrition: detail.nutrition,
          servings: detail.servings,
        ),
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
        borderRadius: BorderRadius.circular(14),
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

/// Stepper jumlah porsi (1–10) dengan tombol −/+ berarea sentuh 48×48dp,
/// seragam dengan Buat Rencana.
class _ServingsStepper extends StatelessWidget {
  const _ServingsStepper({
    required this.selected,
    required this.changing,
    required this.onSelected,
  });

  final int selected;
  final bool changing;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final canDec = !changing && selected > 1;
    final canInc = !changing && selected < 10;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Jumlah Porsi',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    'Sesuaikan takaran bahan (1–10 porsi)',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              key: const ValueKey('recipe-servings-input'),
              mainAxisSize: MainAxisSize.min,
              children: [
                _ServingsCircleButton(
                  icon: Icons.remove_rounded,
                  tooltip: 'Kurangi porsi',
                  onPressed: canDec ? () => onSelected(selected - 1) : null,
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 68),
                  child: Text(
                    '$selected porsi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                _ServingsCircleButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Tambah porsi',
                  onPressed: canInc ? () => onSelected(selected + 1) : null,
                ),
              ],
            ),
          ],
        ),
        if (changing) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(minHeight: 3),
        ],
      ],
    );
  }
}

class _ServingsCircleButton extends StatelessWidget {
  const _ServingsCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 48,
        height: 48,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: enabled ? AppColors.soft : AppColors.canvas,
                shape: BoxShape.circle,
                border: Border.all(
                  color: enabled ? AppColors.green : AppColors.border,
                  width: 1.4,
                ),
              ),
              child: Icon(
                icon,
                size: 18,
                color: enabled ? AppColors.green : AppColors.muted,
              ),
            ),
          ),
        ),
      ),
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
            border: Border.all(color: AppColors.border, width: 1.4),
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
                                fontWeight: FontWeight.w800,
                                color: _tab == i
                                    ? AppColors.onGreen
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
                  'Langkah memasak untuk resep ini belum tersedia.',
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
        ? 'Kurang ${formatAmount(item.missingGrams)} g di Pantry'
        : 'Tersedia di Pantry';

    // Bumbu dapur pokok dianggap sudah ada di dapur, jadi ikut bertanda centang.
    final (icon, color) = item.hasShortage
        ? (Icons.cancel, AppColors.danger)
        : item.tracked || item.commonStaple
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
          '${formatAmount(item.grams)} g',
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
        border: Border.all(color: AppColors.border, width: 1.4),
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
                color: AppColors.onGreen,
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

/// Bar bawah lengket: menampilkan Estimasi Biaya resep (dan tombol "Sudah dimasak"
/// ketika dibuka dari jadwal rencana tersimpan).
class _BottomActionBar extends StatelessWidget {
  const _BottomActionBar({
    required this.cost,
    this.showCookAction = false,
    this.cooked = false,
    this.canUndo = false,
    this.cookingBusy = false,
    this.onToggleCook,
  });

  final int? cost;
  final bool showCookAction;
  final bool cooked;
  final bool canUndo;
  final bool cookingBusy;
  final VoidCallback? onToggleCook;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border, width: 1.4)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Estimasi Biaya',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: cost == null
                        ? Text(
                            'Belum tersedia',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                          )
                        : PricePill(label: formatRupiah(cost!), large: true),
                  ),
                ),
              ],
            ),
            if (showCookAction) ...[
              const SizedBox(height: 12),
              if (cooked)
                OutlinedButton.icon(
                  onPressed: cookingBusy || !canUndo ? null : onToggleCook,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    foregroundColor: AppColors.green,
                    side: BorderSide(color: AppColors.green, width: 1.5),
                  ),
                  icon: cookingBusy
                      ? SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.green,
                          ),
                        )
                      : const Icon(Icons.check_circle_rounded, size: 20),
                  label: Text(
                    canUndo ? 'Sudah dimasak · Urungkan' : 'Sudah dimasak',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                )
              else
                FilledButton.icon(
                  onPressed: cookingBusy ? null : onToggleCook,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: AppColors.onGreen,
                    minimumSize: const Size.fromHeight(50),
                  ),
                  icon: cookingBusy
                      ? SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onGreen,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline_rounded, size: 20),
                  label: const Text(
                    'Sudah dimasak',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
