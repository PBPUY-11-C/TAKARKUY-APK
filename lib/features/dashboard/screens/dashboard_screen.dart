import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_navigation.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/brand_avatar.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/core/widgets/recipe_grid_card.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';
import 'package:takarkuy_apk/features/recipe_book/widgets/recipe_visual.dart';

import '../data/dashboard_models.dart';
import '../providers/dashboard_provider.dart';

export 'market_locator_page.dart';

/// Beranda utama TAKARKUY (Modul 5), terhubung ke `/api/dashboard/summary/`
/// dan `/api/pantry/recipes/?servings=2`.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, this.repository});

  /// Opsional untuk tes widget; kosongkan untuk memakai `ApiClient` dari Provider.
  final DashboardRepository? repository;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => DashboardProvider(
        repository ?? DashboardRepository(context.read<ApiClient?>() ?? ApiClient()),
      )..load(),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  void _goTab(BuildContext context, String path) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(path);
    } else {
      Navigator.pushNamed(context, path);
    }
  }

  void _pushSub(BuildContext context, String path) => openRoute(context, path);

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

    return Scaffold(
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
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      _DashboardHeader(
                        displayName: firstName,
                        avatarKey: avatarKey,
                        today: data.today,
                        activePlanCount: data.plans.length,
                        onOpenMarkets: () => _pushSub(context, AppRoutes.markets),
                        onOpenMyRecipes: () => _pushSub(context, AppRoutes.myRecipes),
                      ),
                      const SizedBox(height: 16),
                      _SearchBarPill(
                        onTap: () => _goTab(context, AppRoutes.resep),
                      ),
                      const SizedBox(height: 16),
                      StaggeredFadeSlide(
                        index: 0,
                        child: _HeroPlanBanner(
                          summary: data,
                          onOpenPlan: (id) =>
                              _pushSub(context, AppRoutes.plannerDetail(id)),
                          onCreatePlan: () =>
                              _pushSub(context, AppRoutes.plannerNew),
                        ),
                      ),
                      const SizedBox(height: 18),
                      StaggeredFadeSlide(
                        index: 1,
                        child: _QuickActionRow(
                          onCreatePlan: () =>
                              _pushSub(context, AppRoutes.plannerNew),
                          onScanReceipt: () =>
                              _pushSub(context, AppRoutes.pantryScan),
                          onMyRecipes: () =>
                              _pushSub(context, AppRoutes.myRecipes),
                          onMarkets: () => _pushSub(context, AppRoutes.markets),
                          onMenuIdeas: () => _goTab(context, AppRoutes.pantry),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _KitchenStatStrip(
                        summary: data,
                        onTapPlans: () => _goTab(context, AppRoutes.planner),
                        onTapPantry: () => _goTab(context, AppRoutes.pantry),
                        onTapHistory: () => _goTab(context, AppRoutes.resep),
                        onTapMyRecipes: () =>
                            _pushSub(context, AppRoutes.myRecipes),
                      ),
                      const SizedBox(height: 22),
                      _SectionTitleRow(
                        title: 'Segera Digunakan',
                        actionLabel: 'Pantry →',
                        onAction: () => _goTab(context, AppRoutes.pantry),
                      ),
                      const SizedBox(height: 10),
                      StaggeredFadeSlide(
                        index: 2,
                        child: _UrgentStockSection(
                          batches: data.stockGroups.urgent,
                          onOpenPantry: () => _goTab(context, AppRoutes.pantry),
                        ),
                      ),
                      const SizedBox(height: 22),
                      _SectionTitleRow(
                        title: 'Resep dari bahanmu',
                        actionLabel: 'lihat semua',
                        onAction: () => _goTab(context, AppRoutes.resep),
                      ),
                      const SizedBox(height: 10),
                      _PantryRecipeGridSection(
                        suggestions: dashboard.suggestions,
                        onOpenRecipe: (code) =>
                            _pushSub(context, AppRoutes.resepDetail(code)),
                        onBrowseRecipes: () => _goTab(context, AppRoutes.resep),
                      ),
                      const SizedBox(height: 22),
                      _SectionTitleRow(
                        title: 'Terakhir Dimasak',
                        actionLabel: 'Semua →',
                        onAction: () => _goTab(context, AppRoutes.resep),
                      ),
                      const SizedBox(height: 10),
                      _RecentCookingSection(
                        entries: data.recentCooking,
                        onOpenRecipe: (code) =>
                            _pushSub(context, AppRoutes.resepDetail(code)),
                      ),
                    ],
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

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.displayName,
    required this.avatarKey,
    required this.today,
    required this.activePlanCount,
    required this.onOpenMarkets,
    required this.onOpenMyRecipes,
  });

  final String displayName;
  final String? avatarKey;
  final DateTime? today;
  final int activePlanCount;
  final VoidCallback onOpenMarkets;
  final VoidCallback onOpenMyRecipes;

  @override
  Widget build(BuildContext context) {
    final dateText = today == null ? 'Hari ini (WIB)' : _formatIndoDate(today!);
    final planNote = activePlanCount > 0
        ? '$activePlanCount rencana aktif hari ini'
        : 'Belum ada rencana aktif hari ini';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        BrandAvatar(avatarKey: avatarKey, name: displayName, size: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'DASHBOARD',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: AppColors.muted,
                    ),
                  ),
                  Text(
                    ' · ',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                  Flexible(
                    child: Text(
                      dateText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Hai, $displayName 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: AppColors.ink,
                ),
              ),
              Text(
                planNote,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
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
          tooltip: 'Resep Saya',
          icon: Icons.menu_book_outlined,
          onTap: onOpenMyRecipes,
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
            width: 44,
            height: 44,
            child: Icon(icon, color: AppColors.green, size: 22),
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
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.search, color: AppColors.muted, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Cari resep hemat atau bahan dapur...',
                  style: TextStyle(fontSize: 14, color: AppColors.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPlanBanner extends StatelessWidget {
  const _HeroPlanBanner({
    required this.summary,
    required this.onOpenPlan,
    required this.onCreatePlan,
  });

  final DashboardSummary summary;
  final ValueChanged<String> onOpenPlan;
  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    final activePlan = summary.plans.isNotEmpty ? summary.plans.first : null;
    final draft = summary.unsavedDraft;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.green, AppColors.greenMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [AppColors.cardShadow],
      ),
      child: activePlan != null
          ? _ActivePlanHeroContent(
              plan: activePlan,
              onOpen: () => onOpenPlan(activePlan.id),
            )
          : draft != null
          ? _DraftHeroContent(draft: draft, onOpen: () => onOpenPlan(draft.id))
          : _EmptyPlanHeroContent(onCreatePlan: onCreatePlan),
    );
  }
}

class _ActivePlanHeroContent extends StatelessWidget {
  const _ActivePlanHeroContent({required this.plan, required this.onOpen});

  final DashboardPlan plan;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final remainingText = plan.remaining == null
        ? 'Estimasi budget belum tersedia'
        : plan.overBudget
        ? 'Melebihi budget ${formatRupiah(plan.remaining!)}'
        : 'Estimasi sisa budget ${formatRupiah(plan.remaining!)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.lime,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                'Menu Hari Ini',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.green,
                ),
              ),
            ),
            const Spacer(),
            Text(
              '${plan.todayMeals.length} jadwal',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.soft,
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
            color: AppColors.surface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          remainingText,
          style: TextStyle(fontSize: 14, color: AppColors.soft),
        ),
        if (plan.todayMeals.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final meal in plan.todayMeals.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.restaurant_menu,
                    size: 16,
                    color: AppColors.lime,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${meal.label} · ${meal.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.surface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          onPressed: onOpen,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.lime,
            foregroundColor: AppColors.green,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          child: const Text(
            'Buka Rencana →',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _DraftHeroContent extends StatelessWidget {
  const _DraftHeroContent({required this.draft, required this.onOpen});

  final DashboardDraft draft;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.lime,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            'Lanjutkan Draft',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.green,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          draft.title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.surface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Ada rencana makan yang belum disimpan ke jadwalmu.',
          style: TextStyle(fontSize: 14, color: AppColors.soft),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: onOpen,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.lime,
            foregroundColor: AppColors.green,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          child: const Text(
            'Buka & Simpan →',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _EmptyPlanHeroContent extends StatelessWidget {
  const _EmptyPlanHeroContent({required this.onCreatePlan});

  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.lime,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            'Budget Meal Planner',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.green,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Belum ada jadwal makan hari ini',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.surface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Susun menu harian sesuai budget dan stok dapurmu agar hemat tanpa sisa.',
          style: TextStyle(fontSize: 14, color: AppColors.soft),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: onCreatePlan,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.lime,
            foregroundColor: AppColors.green,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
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
    required this.onMenuIdeas,
  });

  final VoidCallback onCreatePlan;
  final VoidCallback onScanReceipt;
  final VoidCallback onMyRecipes;
  final VoidCallback onMarkets;
  final VoidCallback onMenuIdeas;

  @override
  Widget build(BuildContext context) {
    final actions = [
      (icon: Icons.calendar_month_outlined, label: 'Buat Plan', onTap: onCreatePlan),
      (icon: Icons.document_scanner_outlined, label: 'Pindai Struk', onTap: onScanReceipt),
      (icon: Icons.menu_book_outlined, label: 'Resep Saya', onTap: onMyRecipes),
      (icon: Icons.storefront_outlined, label: 'Pasar', onTap: onMarkets),
      (icon: Icons.auto_awesome_outlined, label: 'Ide Menu', onTap: onMenuIdeas),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            SizedBox(
              width: 78,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: actions[i].onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      // Ketukan di lingkaran ditangani TakarTapScale (membal + getar); label tetap lewat InkWell.
                      TakarTapScale(
                        scale: 0.92,
                        onTap: actions[i].onTap,
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: AppColors.soft,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Icon(
                            actions[i].icon,
                            color: AppColors.green,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        actions[i].label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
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
      ),
    );
  }
}

class _KitchenStatStrip extends StatelessWidget {
  const _KitchenStatStrip({
    required this.summary,
    required this.onTapPlans,
    required this.onTapPantry,
    required this.onTapHistory,
    required this.onTapMyRecipes,
  });

  final DashboardSummary summary;
  final VoidCallback onTapPlans;
  final VoidCallback onTapPantry;
  final VoidCallback onTapHistory;
  final VoidCallback onTapMyRecipes;

  @override
  Widget build(BuildContext context) {
    final stats = [
      (
        label: 'Rencana Aktif',
        value: '${summary.plans.length}',
        unit: 'rencana',
        onTap: onTapPlans,
      ),
      (
        label: 'Segera Habis',
        value: '${summary.stockCounts.soon}',
        unit: 'batch',
        onTap: onTapPantry,
      ),
      (
        label: 'Total Masak',
        value: '${summary.cookingCount}',
        unit: 'kali',
        onTap: onTapHistory,
      ),
      (
        label: 'Resep Saya',
        value: '${summary.myRecipeCount}',
        unit: 'resep',
        onTap: onTapMyRecipes,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: stats.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.9,
      ),
      itemBuilder: (context, index) {
        final stat = stats[index];
        return TakarCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: stat.onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                stat.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    stat.value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      stat.unit,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitleRow extends StatelessWidget {
  const _SectionTitleRow({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(
            actionLabel,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.green,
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
            SizedBox(width: 12),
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
      height: 126,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: batches.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final batch = batches[index];
          final days = batch.daysLeft;
          final (label, tone) = days == null
              ? ('Belum tahu', StatusPillTone.neutral)
              : days < 0
              ? ('Kedaluwarsa', StatusPillTone.danger)
              : days == 0
              ? ('Hari ini', StatusPillTone.warn)
              : ('$days hari lagi', StatusPillTone.warn);

          return SizedBox(
            width: 196,
            child: TakarCard(
              padding: const EdgeInsets.all(14),
              onTap: onOpenPantry,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  StatusPill(label: label, tone: tone),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        batch.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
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
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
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

class _PantryRecipeGridSection extends StatelessWidget {
  const _PantryRecipeGridSection({
    required this.suggestions,
    required this.onOpenRecipe,
    required this.onBrowseRecipes,
  });

  final List<DashboardRecipeSuggestion> suggestions;
  final ValueChanged<String> onOpenRecipe;
  final VoidCallback onBrowseRecipes;

  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty) {
      return TakarCard(
        onTap: onBrowseRecipes,
        child: Row(
          children: [
            Icon(Icons.restaurant_menu, color: AppColors.green, size: 24),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Tambahkan bahan ke Pantry untuk melihat ide resep otomatis dari stokmu.',
                style: TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ),
          ],
        ),
      );
    }

    final visible = suggestions.take(4).toList();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: visible.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 256,
      ),
      itemBuilder: (context, index) {
        final item = visible[index];
        final isComplete = item.complete;
        final statusLabel = isComplete
            ? 'Semua bahan tersedia'
            : 'butuh ${item.missingIngredients} bahan tambahan';
        final photo = RecipeVisual(recipeName: item.name, compact: true);
        // Tag Hero harus unik per rute: kode resep ganda hanya dapat Hero di kartu pertama.
        final firstOfCode =
            visible.indexWhere((s) => s.recipeCode == item.recipeCode) == index;
        return StaggeredFadeSlide(
          index: index,
          child: RecipeGridCard(
            title: item.name,
            subtitle:
                'Cocok ${item.coveragePercent}% · ${item.maxServings} porsi',
            statusLabel: statusLabel,
            statusTone: isComplete ? StatusPillTone.safe : StatusPillTone.warn,
            statusIcon: isComplete ? Icons.check_circle : Icons.add_circle,
            imageWidget: firstOfCode
                ? Hero(tag: 'recipe-photo-${item.recipeCode}', child: photo)
                : photo,
            onTap: () => onOpenRecipe(item.recipeCode),
          ),
        );
      },
    );
  }
}

class _RecentCookingSection extends StatelessWidget {
  const _RecentCookingSection({
    required this.entries,
    required this.onOpenRecipe,
  });

  final List<DashboardCookingEntry> entries;
  final ValueChanged<String> onOpenRecipe;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return TakarCard(
        child: Row(
          children: [
            Icon(Icons.history, color: AppColors.muted, size: 22),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Masakan yang dicatat dari Buku Resep akan tampil di sini.',
                style: TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ),
          ],
        ),
      );
    }

    return TakarCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.border),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 4,
              ),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.check_circle_outline,
                  color: AppColors.green,
                  size: 20,
                ),
              ),
              title: Text(
                entries[i].recipeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              subtitle: Text(
                '${entries[i].servings} porsi'
                '${entries[i].cookedAt == null ? '' : ' · ${_formatIndoDate(entries[i].cookedAt!)}'}',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              trailing: entries[i].recipeCode == null
                  ? null
                  : Icon(Icons.chevron_right, color: AppColors.muted),
              onTap: entries[i].recipeCode == null
                  ? null
                  : () => onOpenRecipe(entries[i].recipeCode!),
            ),
          ],
        ],
      ),
    );
  }
}

const _indoDays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _indoMonths = [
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

String _formatIndoDate(DateTime date) =>
    '${_indoDays[date.weekday - 1]}, ${date.day} ${_indoMonths[date.month - 1]} ${date.year}';
