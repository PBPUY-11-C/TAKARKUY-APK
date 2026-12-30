import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_navigation.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/takar_aurora_background.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/brand_avatar.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/core/widgets/recipe_grid_card.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';
import 'package:takarkuy_apk/features/planner/data/plan_models.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_repository.dart';
import 'package:takarkuy_apk/features/recipe_book/widgets/recipe_visual.dart';

import '../data/dashboard_models.dart';
import '../providers/dashboard_provider.dart';

export 'market_locator_page.dart';

/// Beranda utama TAKARKUY (Modul 5), terhubung ke `/api/dashboard/summary/`
/// dan `/api/recipes/`.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, this.repository});

  /// Opsional untuk tes widget; kosongkan untuk memakai `ApiClient` dari Provider.
  final DashboardRepository? repository;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => DashboardProvider(
        repository ??
            DashboardRepository(context.read<ApiClient?>() ?? ApiClient()),
      )..load(),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatefulWidget {
  const _DashboardView();

  @override
  State<_DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<_DashboardView> {
  bool? _wasVisible;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (_wasVisible == false && visible) {
      final provider = context.read<DashboardProvider>();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) provider.load(silent: true);
      });
    }
    _wasVisible = visible;
  }

  void _goTab(BuildContext context, String path) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(path);
    } else {
      Navigator.pushNamed(context, path);
    }
  }

  Future<void> _pushSub(BuildContext context, String path) async {
    await openRoute(context, path);
    if (!context.mounted) return;
    await context.read<DashboardProvider>().load(silent: true);
  }

  /// Rencana yang baru disusun langsung dibuka, sama seperti dari tab Planner.
  Future<void> _createPlan(BuildContext context) async {
    final plan = await openRoute<Object?>(context, AppRoutes.plannerNew);
    if (!context.mounted) return;
    if (plan is PlanDetail) {
      return _pushSub(context, AppRoutes.plannerDetail(plan.summary.id));
    }
    await context.read<DashboardProvider>().load(silent: true);
  }

  Future<void> _openFavorites(BuildContext context) async {
    final api = context.read<ApiClient?>() ?? ApiClient();
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _FavoriteRecipesSheet(
        repository: RecipeRepository(api),
        onOpenRecipe: (code) {
          Navigator.pop(context);
          _pushSub(context, AppRoutes.resepDetail(code));
        },
        onBrowseRecipes: () {
          Navigator.pop(context);
          _goTab(context, AppRoutes.resep);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final auth = context.watch<AuthState?>();
    final summary = dashboard.summary;

    final rawName =
        (auth?.profile?['full_name'] as String?)?.trim().isNotEmpty == true
        ? (auth!.profile!['full_name'] as String).trim()
        : (auth?.username?.trim().isNotEmpty == true
              ? auth!.username!.trim()
              : 'Penakar');
    final firstName = rawName.split(RegExp(r'\s+')).first;
    final avatarKey = auth?.profile?['avatar'] as String?;

    return TakarAuroraBackground(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: AsyncStateView(
          loading: dashboard.loading,
          hasData: dashboard.hasData,
          error: dashboard.error,
          onRetry: dashboard.load,
          builder: (context) {
            final data = summary ?? const DashboardSummary();
            return RefreshIndicator(
              onRefresh: dashboard.load,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 108),
                    children: [
                      _DashboardHeader(
                        displayName: firstName,
                        avatarKey: avatarKey,
                        today: data.today,
                        activePlanCount: data.plans.length,
                        onOpenMarkets: () =>
                            _pushSub(context, AppRoutes.markets),
                        onOpenFavorites: () => _openFavorites(context),
                      ),
                      const SizedBox(height: 18),
                      _SearchBarPill(
                        onTap: () => _goTab(context, AppRoutes.resep),
                      ),
                      const SizedBox(height: 18),
                      StaggeredFadeSlide(
                        index: 0,
                        child: _HeroPlanBanner(
                          summary: data,
                          cookingSlotId: dashboard.cookingSlotId,
                          onCookMeal: (meal) async {
                            final res = await dashboard.cookTodayMeal(meal);
                            if (!context.mounted) return;
                            if (res == null) {
                              showAppSnackBar(
                                context,
                                dashboard.actionError ??
                                    'Gagal menandai sudah dimasak.',
                                error: true,
                              );
                              return;
                            }
                            showAppSnackBar(
                              context,
                              'Sudah dimasak! Stok dapur diperbarui.',
                              success: true,
                              actionLabel: 'Urungkan',
                              onAction: () async {
                                final ok = await dashboard.undoCookTodayMeal(
                                  meal,
                                );
                                if (!context.mounted) return;
                                showAppSnackBar(
                                  context,
                                  ok
                                      ? 'Status masak dibatalkan, stok dikembalikan.'
                                      : (dashboard.actionError ??
                                            'Gagal membatalkan status masak.'),
                                  success: ok,
                                  error: !ok,
                                );
                              },
                            );
                          },
                          onUndoCookMeal: (meal) async {
                            final ok = await dashboard.undoCookTodayMeal(meal);
                            if (!context.mounted) return;
                            showAppSnackBar(
                              context,
                              ok
                                  ? 'Status masak dibatalkan, stok dikembalikan.'
                                  : (dashboard.actionError ??
                                        'Gagal membatalkan status masak.'),
                              success: ok,
                              error: !ok,
                            );
                          },
                          onOpenPlan: (id) =>
                              _pushSub(context, AppRoutes.plannerDetail(id)),
                          onOpenPlanner: () =>
                              _goTab(context, AppRoutes.planner),
                          onCreatePlan: () => _createPlan(context),
                        ),
                      ),
                      const SizedBox(height: 20),
                      StaggeredFadeSlide(
                        index: 1,
                        child: _QuickActionRow(
                          onCreatePlan: () => _createPlan(context),
                          onScanReceipt: () =>
                              _pushSub(context, AppRoutes.pantryScan),
                          onMyRecipes: () =>
                              _pushSub(context, AppRoutes.myRecipes),
                          onMarkets: () =>
                              _pushSub(context, AppRoutes.markets),
                        ),
                      ),
                      if (data.stockGroups.urgent.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        _SectionTitleRow(
                          title: 'Hampir Kedaluwarsa',
                          actionLabel: 'Pantry',
                          onAction: () => _goTab(context, AppRoutes.pantry),
                        ),
                        const SizedBox(height: 10),
                        StaggeredFadeSlide(
                          index: 2,
                          child: _UrgentStockSection(
                            batches: data.stockGroups.urgent,
                            onOpenPantry: () =>
                                _goTab(context, AppRoutes.pantry),
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      _SectionTitleRow(
                        title: 'Rekomendasi Resep',
                        actionLabel: 'Lihat Semua',
                        underlineAction: true,
                        onAction: () => _goTab(context, AppRoutes.resep),
                      ),
                      const SizedBox(height: 10),
                      _RecommendedRecipeGridSection(
                        recipes: dashboard.recommendedRecipes,
                        loading: dashboard.recommendationsLoading,
                        error: dashboard.recommendationsError,
                        onRetry: dashboard.loadRecommendations,
                        onOpenRecipe: (code) =>
                            _pushSub(context, AppRoutes.resepDetail(code)),
                        onBrowseRecipes: () => _goTab(context, AppRoutes.resep),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.displayName,
    required this.avatarKey,
    required this.today,
    required this.activePlanCount,
    required this.onOpenMarkets,
    required this.onOpenFavorites,
  });

  final String displayName;
  final String? avatarKey;
  final DateTime? today;
  final int activePlanCount;
  final VoidCallback onOpenMarkets;
  final VoidCallback onOpenFavorites;

  @override
  Widget build(BuildContext context) {
    final dateText = _formatIndoFullDate(today ?? DateTime.now());

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        BrandAvatar(avatarKey: avatarKey, name: displayName, size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hai, $displayName 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                dateText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _CircleHeaderButton(
          tooltip: 'Pasar Terdekat',
          icon: Icons.location_on_outlined,
          onTap: onOpenMarkets,
        ),
        const SizedBox(width: 8),
        _CircleHeaderButton(
          tooltip: 'Resep Favorit',
          icon: Icons.favorite_border_rounded,
          onTap: onOpenFavorites,
        ),
      ],
    );
  }
}

class _CircleHeaderButton extends StatelessWidget {
  const _CircleHeaderButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: CircleBorder(side: BorderSide(color: AppColors.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: AppColors.ink, size: 20),
          ),
        ),
      ),
    );
  }
}

class _SearchBarPill extends StatelessWidget {
  const _SearchBarPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: AppColors.muted, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Cari resep atau bahan…',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: AppColors.muted),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.green,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.tune_rounded,
                  color: AppColors.onGreen,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hero Banner Beranda bergaya Kue Lapis Modern:
/// - Mode Terang: Playful Jambu Pink spotlight (`#FF94C6 -> #FFB7D8`) dengan tinta `#0E291D`
/// - Mode Gelap: Velvety Rose-Charcoal (`#261D24 -> #32212E -> #1C2B24`) berbingkai `#59394C`
///   dengan teks `#FAF4F7` dan tombol Pandan Mint `#2EC47F`.
class _HeroPlanBanner extends StatelessWidget {
  const _HeroPlanBanner({
    required this.summary,
    this.cookingSlotId,
    this.onCookMeal,
    this.onUndoCookMeal,
    required this.onOpenPlan,
    required this.onOpenPlanner,
    required this.onCreatePlan,
  });

  final DashboardSummary summary;
  final int? cookingSlotId;
  final ValueChanged<DashboardMeal>? onCookMeal;
  final ValueChanged<DashboardMeal>? onUndoCookMeal;
  final ValueChanged<String> onOpenPlan;
  final VoidCallback onOpenPlanner;
  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activePlan = summary.plans.isNotEmpty ? summary.plans.first : null;
    final draft = summary.unsavedDraft;
    final heroBorder = AppColors.heroBorder;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: AppColors.heroGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: heroBorder.a > 0
            ? Border.all(color: heroBorder, width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.10),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _HeroPatternPainter(isDark: isDark)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: activePlan != null
                ? _ActivePlanHeroContent(
                    plan: activePlan,
                    isDark: isDark,
                    cookingSlotId: cookingSlotId,
                    onCookMeal: onCookMeal,
                    onUndoCookMeal: onUndoCookMeal,
                    onOpen: () => onOpenPlan(activePlan.id),
                  )
                : draft != null
                ? _DraftHeroContent(
                    draft: draft,
                    isDark: isDark,
                    onOpen: () => onOpenPlan(draft.id),
                  )
                : summary.weekHasMeals
                ? _UpcomingPlanHeroContent(
                    week: summary.week,
                    isDark: isDark,
                    onOpenPlanner: onOpenPlanner,
                  )
                : _EmptyPlanHeroContent(
                    isDark: isDark,
                    onCreatePlan: onCreatePlan,
                  ),
          ),
        ],
      ),
    );
  }
}

class _HeroPatternPainter extends CustomPainter {
  const _HeroPatternPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = isDark
          ? const Color(0xFFFF9BC8).withValues(alpha: 0.14)
          : Colors.white.withValues(alpha: 0.34);

    final wave1 = Path()
      ..moveTo(-16, size.height * 0.22)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.04,
        size.width * 0.48,
        size.height * 0.36,
        size.width * 0.72,
        size.height * 0.18,
      )
      ..quadraticBezierTo(
        size.width * 0.9,
        size.height * 0.06,
        size.width + 16,
        size.height * 0.14,
      );
    canvas.drawPath(wave1, paint);

    final wave2 = Path()
      ..moveTo(-16, size.height * 0.45)
      ..cubicTo(
        size.width * 0.26,
        size.height * 0.25,
        size.width * 0.52,
        size.height * 0.56,
        size.width * 0.78,
        size.height * 0.38,
      )
      ..quadraticBezierTo(
        size.width * 0.92,
        size.height * 0.28,
        size.width + 16,
        size.height * 0.34,
      );
    canvas.drawPath(wave2, paint..strokeWidth = 1.1);

    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.16),
      62,
      paint..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(_HeroPatternPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _HeroTagPill extends StatelessWidget {
  const _HeroTagPill({required this.label, required this.isDark});

  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0x26FF9BC8)
            : const Color(0xFF0E291D),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: isDark
            ? Border.all(color: const Color(0x40FF9BC8))
            : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: isDark ? const Color(0xFFFFD6E9) : AppColors.yellow,
        ),
      ),
    );
  }
}

class _ActivePlanHeroContent extends StatelessWidget {
  const _ActivePlanHeroContent({
    required this.plan,
    required this.isDark,
    this.cookingSlotId,
    this.onCookMeal,
    this.onUndoCookMeal,
    required this.onOpen,
  });

  final DashboardPlan plan;
  final bool isDark;
  final int? cookingSlotId;
  final ValueChanged<DashboardMeal>? onCookMeal;
  final ValueChanged<DashboardMeal>? onUndoCookMeal;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final heroInk = AppColors.heroInk;
    final subInk = heroInk.withValues(alpha: isDark ? 0.82 : 0.78);
    final budgetCaption = plan.overBudget ? 'Melebihi Budget' : 'Sisa Budget';
    final budgetAmount = plan.remaining == null
        ? 'Belum tersedia'
        : formatRupiah(plan.remaining!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _HeroTagPill(label: 'MENU HARI INI', isDark: isDark),
            const Spacer(),
            Text(
              '${plan.todayMeals.length} jadwal',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: subInk,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          plan.title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: heroInk,
          ),
        ),
        if (plan.todayMeals.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final meal in plan.todayMeals.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  Icon(
                    meal.isCooked
                        ? Icons.check_circle_rounded
                        : _mealTimeIcon(meal.label),
                    size: 16,
                    color: meal.isCooked
                        ? (isDark ? AppColors.green : const Color(0xFF005935))
                        : (isDark ? AppColors.pink : const Color(0xFF0E291D)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${meal.label} - ${meal.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: heroInk,
                        decoration:
                            meal.isCooked ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  if (meal.slotId != null &&
                      (meal.canCook || (meal.isCooked && meal.canUndo))) ...[
                    const SizedBox(width: 6),
                    _HeroCookChip(
                      isCooked: meal.isCooked,
                      busy: cookingSlotId == meal.slotId,
                      isDark: isDark,
                      onTap: meal.isCooked
                          ? () => onUndoCookMeal?.call(meal)
                          : () => onCookMeal?.call(meal),
                    ),
                  ],
                ],
              ),
            ),
        ],
        const SizedBox(height: 10),
        Divider(
          height: 1,
          color: heroInk.withValues(alpha: isDark ? 0.16 : 0.14),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    budgetCaption,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: subInk,
                    ),
                  ),
                  const SizedBox(height: 4),
                  plan.remaining != null
                      ? PricePill(label: budgetAmount)
                      : Text(
                          budgetAmount,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: heroInk,
                          ),
                        ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: onOpen,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.green,
                foregroundColor: AppColors.onGreen,
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                elevation: 0,
              ),
              child: const Text(
                'Lihat Jadwal',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroCookChip extends StatelessWidget {
  const _HeroCookChip({
    required this.isCooked,
    required this.busy,
    required this.isDark,
    required this.onTap,
  });

  final bool isCooked;
  final bool busy;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = isCooked
        ? (isDark ? const Color(0x282EC47F) : Colors.white.withValues(alpha: 0.72))
        : (isDark ? AppColors.green : const Color(0xFF0E291D));
    final fg = isCooked
        ? (isDark ? AppColors.green : const Color(0xFF005935))
        : (isDark ? AppColors.onGreen : Colors.white);

    return Material(
      color: bg,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: busy
              ? SizedBox.square(
                  dimension: 13,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                )
              : Text(
                  isCooked ? 'Batal masak' : 'Sudah dimasak',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
        ),
      ),
    );
  }
}

class _DraftHeroContent extends StatelessWidget {
  const _DraftHeroContent({
    required this.draft,
    required this.isDark,
    required this.onOpen,
  });

  final DashboardDraft draft;
  final bool isDark;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final heroInk = AppColors.heroInk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeroTagPill(label: 'Lanjutkan Draft', isDark: isDark),
        const SizedBox(height: 12),
        Text(
          draft.title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: heroInk,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Ada rencana makan yang belum disimpan ke jadwalmu.',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: heroInk.withValues(alpha: 0.82),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: onOpen,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.green,
            foregroundColor: AppColors.onGreen,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          child: const Text(
            'Buka & Simpan',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _UpcomingPlanHeroContent extends StatelessWidget {
  const _UpcomingPlanHeroContent({
    required this.week,
    required this.isDark,
    required this.onOpenPlanner,
  });

  final List<DashboardWeekDay> week;
  final bool isDark;
  final VoidCallback onOpenPlanner;

  @override
  Widget build(BuildContext context) {
    final heroInk = AppColors.heroInk;
    final nextDay = week.firstWhere(
      (d) => d.meals.isNotEmpty,
      orElse: () => const DashboardWeekDay(date: null, meals: []),
    );
    final title = nextDay.meals.isNotEmpty && nextDay.meals.first.planTitle.isNotEmpty
        ? nextDay.meals.first.planTitle
        : 'Rencana Makan Terjadwal';
    final dayLabel = nextDay.date == null
        ? 'Jadwal mendatang'
        : _formatIndoShortDate(nextDay.date!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _HeroTagPill(label: 'MENU MENDATANG', isDark: isDark),
            const Spacer(),
            Text(
              dayLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: heroInk.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
            color: heroInk,
          ),
        ),
        if (nextDay.meals.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final meal in nextDay.meals.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  Icon(
                    _mealTimeIcon(meal.label),
                    size: 16,
                    color: isDark ? AppColors.pink : const Color(0xFF0E291D),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${meal.label} - ${meal.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: heroInk,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 14),
        FilledButton(
          onPressed: onOpenPlanner,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.green,
            foregroundColor: AppColors.onGreen,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            elevation: 0,
          ),
          child: const Text(
            'Lihat Jadwal',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _EmptyPlanHeroContent extends StatelessWidget {
  const _EmptyPlanHeroContent({
    required this.isDark,
    required this.onCreatePlan,
  });

  final bool isDark;
  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    final heroInk = AppColors.heroInk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeroTagPill(label: 'Rencana Makan Hemat', isDark: isDark),
        const SizedBox(height: 12),
        Text(
          'Belum ada jadwal makan hari ini',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: heroInk,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Susun menu harian sesuai budget dan stok dapurmu agar hemat tanpa sisa.',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: heroInk.withValues(alpha: 0.84),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: onCreatePlan,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.green,
            foregroundColor: AppColors.onGreen,
            minimumSize: const Size(0, 46),
            padding: const EdgeInsets.symmetric(horizontal: 20),
          ),
          child: const Text(
            'Susun Rencana Makan',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _QuickActionRow extends StatelessWidget {
  const _QuickActionRow({
    required this.onCreatePlan,
    required this.onScanReceipt,
    required this.onMyRecipes,
    required this.onMarkets,
  });

  final VoidCallback onCreatePlan;
  final VoidCallback onScanReceipt;
  final VoidCallback onMyRecipes;
  final VoidCallback onMarkets;

  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        icon: Icons.calendar_month_outlined,
        label: 'Buat Rencana',
        bg: AppColors.soft,
        fg: AppColors.green,
        border: AppColors.sageSoft,
        onTap: onCreatePlan,
      ),
      (
        icon: Icons.document_scanner_outlined,
        label: 'Pindai Struk',
        bg: AppColors.pinkSoft,
        fg: AppColors.pinkText,
        border: AppColors.pinkBorder,
        onTap: onScanReceipt,
      ),
      (
        icon: Icons.menu_book_outlined,
        label: 'Resepku',
        bg: AppColors.yellowSoft,
        fg: AppColors.warn,
        border: AppColors.border,
        onTap: onMyRecipes,
      ),
      (
        icon: Icons.storefront_outlined,
        label: 'Pasar',
        bg: AppColors.soft,
        fg: AppColors.green,
        border: AppColors.sageSoft,
        onTap: onMarkets,
      ),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              hoverColor: Colors.transparent,
              focusColor: Colors.transparent,
              highlightColor: Colors.transparent,
              splashColor: Colors.transparent,
              onTap: actions[i].onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border, width: 1.4),
                  boxShadow: [AppColors.cardShadow],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Ketukan di ikon ditangani TakarTapScale (membal + getar); label tetap lewat InkWell.
                    TakarTapScale(
                      scale: 0.92,
                      onTap: actions[i].onTap,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: actions[i].bg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: actions[i].border),
                        ),
                        child: Icon(
                          actions[i].icon,
                          color: actions[i].fg,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      actions[i].label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionTitleRow extends StatelessWidget {
  const _SectionTitleRow({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    this.underlineAction = false,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;
  final bool underlineAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            minimumSize: const Size(48, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            actionLabel,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: underlineAction ? AppColors.green : AppColors.muted,
              decoration: underlineAction ? TextDecoration.underline : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _UrgentStockSection extends StatelessWidget {
  const _UrgentStockSection({
    required this.batches,
    required this.onOpenPantry,
  });

  final List<DashboardStockBatch> batches;
  final VoidCallback onOpenPantry;

  @override
  Widget build(BuildContext context) {
    if (batches.isEmpty) {
      return TakarCard(
        onTap: onOpenPantry,
        child: Row(
          children: [
            Icon(Icons.check_circle_outline, color: AppColors.green, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Semua bahan dapurmu masih aman. Belum ada stok yang segera kedaluwarsa.',
                style: TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: batches.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final batch = batches[index];
          final days = batch.daysLeft;
          final (label, tone) = days == null
              ? ('Tanpa tanggal', StatusPillTone.neutral)
              : days < 0
              ? ('Kedaluwarsa', StatusPillTone.danger)
              : days == 0
              ? ('Hari ini', StatusPillTone.warn)
              : days <= 1
              ? ('$days hari lagi', StatusPillTone.danger)
              : ('$days hari lagi', StatusPillTone.warn);

          return SizedBox(
            width: 224,
            child: TakarCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: onOpenPantry,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          batch.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          batch.quantityText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 0,
                    child: StatusPill(label: label, tone: tone),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RecommendedRecipeGridSection extends StatelessWidget {
  const _RecommendedRecipeGridSection({
    required this.recipes,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onOpenRecipe,
    required this.onBrowseRecipes,
  });

  final List<RecipeSummary> recipes;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<String> onOpenRecipe;
  final VoidCallback onBrowseRecipes;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[];
    final seenHeroCodes = <String>{};

    if (recipes.isNotEmpty) {
      final visible = recipes.take(12).toList();
      for (var index = 0; index < visible.length; index++) {
        final item = visible[index];
        final stockMatch = item.stockMatch;
        final isComplete = stockMatch?.complete == true;
        final missingCount = stockMatch?.missingIngredients.length ?? 0;

        final (statusLabel, statusTone, statusIcon) = isComplete
            ? ('Semua bahan tersedia', StatusPillTone.safe, Icons.check_circle)
            : missingCount > 0
            ? (
                'Kurang $missingCount bahan',
                StatusPillTone.warn,
                Icons.add_circle,
              )
            : (
                null,
                StatusPillTone.neutral,
                null,
              );

        final shortMeal = switch (item.mealType) {
          'sarapan' => 'Pagi',
          'makan_siang' => 'Siang',
          'makan_malam' => 'Malam',
          _ => item.mealLabel,
        };
        final price = item.cost != null ? formatRupiah(item.cost!) : null;
        final photo = RecipeVisual(
          recipeName: item.name,
          mealType: item.mealType,
          photo: item.photo,
          compact: true,
        );
        final addHero = seenHeroCodes.add(item.recipeCode);

        cards.add(
          StaggeredFadeSlide(
            index: index % 4,
            child: RecipeGridCard(
              title: item.name,
              subtitle: shortMeal,
              price: price,
              statusLabel: statusLabel,
              statusTone: statusTone,
              statusIcon: statusIcon,
              imageWidget: addHero
                  ? Hero(tag: 'recipe-photo-${item.recipeCode}', child: photo)
                  : photo,
              onTap: () => onOpenRecipe(item.recipeCode),
            ),
          ),
        );
      }
    }

    if (cards.isEmpty && loading) {
      return Semantics(
        label: 'Memuat rekomendasi resep…',
        child: const TakarShimmer(child: TakarSkeletonCard()),
      );
    }
    if (cards.isEmpty && error != null) {
      return TakarCard(
        child: Row(
          children: [
            Icon(Icons.cloud_off_outlined, color: AppColors.muted, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                error!,
                style: TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
          ],
        ),
      );
    }
    if (cards.isEmpty) {
      return TakarCard(
        onTap: onBrowseRecipes,
        child: Row(
          children: [
            Icon(Icons.restaurant_menu, color: AppColors.green, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Jelajahi katalog resep Nusantara untuk inspirasi masakan hari ini.',
                style: TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ),
          ],
        ),
      );
    }

    if (cards.length <= 2) {
      return _CenteredRecipeCarousel(cards: cards);
    }

    final split = (cards.length + 1) ~/ 2;
    final row1 = cards.sublist(0, split);
    final row2 = cards.sublist(split);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CenteredRecipeCarousel(cards: row1, reverseDirection: false),
        const SizedBox(height: 10),
        _CenteredRecipeCarousel(cards: row2, reverseDirection: true),
      ],
    );
  }
}

/// Carousel resep terpusat: 1 kartu utuh di tengah dengan potongan kartu kiri & kanan
/// mengintip rapi, berputar konsisten dan berhenti saat digeser pengguna.
class _CenteredRecipeCarousel extends StatefulWidget {
  const _CenteredRecipeCarousel({
    required this.cards,
    this.reverseDirection = false,
  });

  final List<Widget> cards;
  final bool reverseDirection;

  @override
  State<_CenteredRecipeCarousel> createState() =>
      _CenteredRecipeCarouselState();
}

class _CenteredRecipeCarouselState extends State<_CenteredRecipeCarousel> {
  late final bool _loop = widget.cards.length >= 3;
  late final int _initialPage = _loop ? widget.cards.length * 100 : 0;
  late final PageController _controller = PageController(
    viewportFraction: 0.66,
    initialPage: _initialPage,
  );
  Timer? _timer;
  bool _userDragging = false;
  late double _currentPage = _initialPage.toDouble();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startAutoRotate();
    });
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final p = _controller.page;
    if (p != null && p != _currentPage) {
      setState(() => _currentPage = p);
    }
  }

  void _startAutoRotate() {
    if (!_loop) return;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 3200), (_) {
      if (!mounted || _userDragging || !_controller.hasClients) return;
      if (TakarMotion.reduced(context)) return;
      final current = _controller.page?.round() ?? _initialPage;
      final next = widget.reverseDirection ? current - 1 : current + 1;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 620),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.cards.length;
    return SizedBox(
      height: 316,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollStartNotification &&
              notification.dragDetails != null) {
            _userDragging = true;
          } else if (notification is ScrollEndNotification) {
            _userDragging = false;
          }
          return false;
        },
        child: PageView.builder(
          controller: _controller,
          itemCount: _loop ? null : total,
          padEnds: true,
          itemBuilder: (_, rawIndex) {
            final idx = rawIndex % total;
            final distance = (rawIndex - _currentPage).abs().clamp(0.0, 1.0);
            final scale = 1.0 - (distance * 0.08);
            final opacity = 1.0 - (distance * 0.18);
            return Transform.scale(
              scale: scale,
              child: Opacity(
                opacity: opacity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: widget.cards[idx],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FavoriteRecipesSheet extends StatefulWidget {
  const _FavoriteRecipesSheet({
    required this.repository,
    required this.onOpenRecipe,
    required this.onBrowseRecipes,
  });

  final RecipeRepository repository;
  final ValueChanged<String> onOpenRecipe;
  final VoidCallback onBrowseRecipes;

  @override
  State<_FavoriteRecipesSheet> createState() => _FavoriteRecipesSheetState();
}

class _FavoriteRecipesSheetState extends State<_FavoriteRecipesSheet> {
  List<FavoriteRecipeItem>? _items;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.repository.listFavorites();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items ?? const <FavoriteRecipeItem>[];
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.favorite_rounded,
                    color: AppColors.danger,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Resep Favorit',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  if (!_loading && items.isNotEmpty)
                    Text(
                      '${items.length} resep',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    children: [
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: AppColors.muted),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _load,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                )
              else if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.soft,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.favorite_border_rounded,
                          color: AppColors.green,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Belum ada resep favorit',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ketuk ikon hati pada resep yang kamu suka agar mudah ditemukan lagi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.green,
                          foregroundColor: AppColors.surface,
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: widget.onBrowseRecipes,
                        child: const Text(
                          'Jelajahi Resep',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: AppColors.border),
                    itemBuilder: (_, index) {
                      final item = items[index];
                      return InkWell(
                        onTap: () => widget.onOpenRecipe(item.recipeCode),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: SizedBox(
                                  width: 52,
                                  height: 52,
                                  child: RecipeVisual(
                                    recipeName: item.name,
                                    photo: item.photo,
                                    compact: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.muted,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _mealTimeIcon(String label) {
  final lower = label.toLowerCase();
  if (lower.contains('sarapan') || lower.contains('pagi')) {
    return Icons.wb_sunny_outlined;
  }
  if (lower.contains('siang')) {
    return Icons.restaurant_rounded;
  }
  if (lower.contains('malam')) {
    return Icons.nightlight_outlined;
  }
  return Icons.restaurant_menu_rounded;
}

const _indoMonthsFull = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String _formatIndoFullDate(DateTime date) =>
    '${weekdayNames[date.weekday - 1]}, ${date.day} ${_indoMonthsFull[date.month - 1]} ${date.year}';

String _formatIndoShortDate(DateTime date) =>
    '${weekdayNames[date.weekday - 1]}, ${date.day} ${shortMonthNames[date.month - 1]}';
