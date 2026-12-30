import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_navigation.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_aurora_background.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';
import 'package:takarkuy_apk/features/recipe_book/widgets/recipe_visual.dart';

import '../data/plan_models.dart';
import '../data/planner_repository.dart';
import '../providers/plan_detail_provider.dart';
import '../widgets/nutrition_ring.dart';
import '../widgets/planner_pill.dart';

/// Halaman hasil rencana: ringkasan budget, tab Jadwal/Belanja/Gizi, simpan, hapus,
/// aksi "Sudah dimasak", "Ganti Menu" (alternatives -> preview -> apply),
/// dan "Masukkan Belanjaan ke Dapurku".
/// Ditutup dengan `Navigator.pop(context, true)` setelah rencana dihapus.
class PlanDetailPage extends StatelessWidget {
  const PlanDetailPage({super.key, required this.planId});

  final String planId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
        final api = context.read<ApiClient?>() ?? ApiClient();
        return PlanDetailProvider(
          PlannerRepository(api),
          planId: planId,
        )..load();
      },
      child: const _PlanDetailScaffold(),
    );
  }
}

/// Meminta konfirmasi lalu menghapus rencana; true bila terhapus. Dipakai halaman HP dan panel tablet.
Future<bool> _confirmDelete(BuildContext context, PlanDetailProvider detail) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
                size: 26,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Hapus rencana ini?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Jadwal dan daftar belanjanya ikut terhapus. Stok Pantry tidak berubah.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      side: BorderSide(color: AppColors.border),
                      minimumSize: const Size(0, 44),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 44),
                      shape: const StadiumBorder(),
                      elevation: 0,
                      textStyle: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Hapus'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (yes != true || !context.mounted) return false;
  if (await detail.delete()) return true;
  if (context.mounted) {
    showAppSnackBar(
      context,
      detail.saveError ?? 'Rencana gagal dihapus. Coba lagi, ya.',
      error: true,
    );
  }
  return false;
}

/// Membuka lembar simpan judul dan tanggal untuk rencana yang sudah dimuat; true bila tersimpan.
/// Setelah draft disimpan, `detail.planId` berisi id baru dari server.
Future<bool> showPlanSaveSheet(BuildContext context, PlanDetailProvider detail) async {
  // Pesan gagal dari percobaan sebelumnya tidak boleh muncul lagi saat lembar dibuka ulang.
  detail.saveError = null;
  final saved = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (_) => ChangeNotifierProvider.value(value: detail, child: const _SaveSheet()),
  );
  if (saved == true && context.mounted) {
    showAppSnackBar(context, 'Rencana tersimpan.', success: true);
  }
  return saved == true;
}

/// Membuka bottom sheet "Ganti Menu" (`alternatives` -> `preview` -> `apply`).
Future<void> _showSwapMealSheet(
  BuildContext context, {
  required PlanDetailProvider detail,
  required int dayNumber,
  required PlanMeal meal,
}) async {
  final applied = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => ChangeNotifierProvider.value(
      value: detail,
      child: _SwapMealSheet(dayNumber: dayNumber, meal: meal),
    ),
  );
  if (applied == true && context.mounted) {
    showAppSnackBar(
      context,
      'Menu diganti! Simpan perubahan bila sudah cocok.',
      success: true,
    );
  }
}

String _saveLabel(PlanDetail plan) => plan.summary.isDraft ? 'Simpan Rencana' : 'Edit Judul & Tanggal';

StatusPill _statusPill(PlanDetail plan) => StatusPill(
      label: plan.summary.isDraft ? 'Draft' : 'Tersimpan',
      tone: plan.summary.isDraft ? StatusPillTone.warn : StatusPillTone.safe,
    );

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 48,
        height: 48,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Center(
            child: Material(
              color: AppColors.surface,
              shape: CircleBorder(side: BorderSide(color: AppColors.border)),
              elevation: 1,
              shadowColor: Colors.black.withValues(alpha: 0.08),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(icon, size: 19, color: AppColors.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanDetailScaffold extends StatelessWidget {
  const _PlanDetailScaffold();

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<PlanDetailProvider>();
    final plan = detail.plan;
    return TakarAuroraBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          titleSpacing: 8,
          leadingWidth: 62,
          leading: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Center(
              child: _CircleActionButton(
                tooltip: 'Kembali',
                icon: Icons.arrow_back,
                onTap: () => Navigator.pop(context),
              ),
            ),
          ),
          title: Text(
            plan?.summary.title ?? 'Rencana',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: AppColors.ink,
            ),
          ),
          actions: [
            if (plan != null) ...[
              Center(
                child: _CircleActionButton(
                  tooltip: _saveLabel(plan),
                  icon: Icons.edit_outlined,
                  onTap: detail.busy
                      ? null
                      : () => showPlanSaveSheet(context, detail),
                ),
              ),
              const SizedBox(width: 8),
              Center(
                child: PopupMenuButton<String>(
                  tooltip: 'Pilihan lain',
                  color: AppColors.surface,
                  surfaceTintColor: Colors.transparent,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: AppColors.border),
                  ),
                  onSelected: (_) async {
                    if (await _confirmDelete(context, detail) &&
                        context.mounted) {
                      Navigator.pop(context, true);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.danger,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Hapus Rencana',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  child: Material(
                    color: AppColors.surface,
                    shape: CircleBorder(side: BorderSide(color: AppColors.border)),
                    elevation: 1,
                    shadowColor: Colors.black.withValues(alpha: 0.08),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.more_horiz_rounded,
                        size: 20,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
            ],
          ],
        ),
        body: AsyncStateView(
          loading: detail.loading,
          hasData: plan != null,
          error: detail.error,
          onRetry: detail.load,
          builder: (context) => PlanDetailBody(plan: plan!),
        ),
        bottomNavigationBar: plan == null || !plan.summary.isDraft
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: AppColors.onGreen,
                      minimumSize: const Size.fromHeight(52),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: detail.busy
                        ? null
                        : () => showPlanSaveSheet(context, detail),
                    child: Text(
                      _saveLabel(plan),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Hasil rencana untuk panel kanan tablet: judul, status, simpan, dan hapus di atas, tanpa AppBar.
class PlanDetailPane extends StatelessWidget {
  const PlanDetailPane({super.key, required this.planId, required this.onChanged, required this.onDeleted});

  final String planId;

  /// Dipanggil dengan id rencana setelah judul atau tanggal tersimpan; draft yang disimpan mendapat id baru.
  final ValueChanged<String> onChanged;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
        final api = context.read<ApiClient?>() ?? ApiClient();
        return PlanDetailProvider(
          PlannerRepository(api),
          planId: planId,
        )..load();
      },
      child: Builder(builder: (context) {
        final detail = context.watch<PlanDetailProvider>();
        final plan = detail.plan;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (plan != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(plan.summary.title,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: AppColors.ink,
                          )),
                    ),
                    _statusPill(plan),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: AppColors.onGreen,
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: detail.busy
                          ? null
                          : () async {
                              if (await showPlanSaveSheet(context, detail)) onChanged(detail.planId);
                            },
                      child: Text(_saveLabel(plan)),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Pilihan lain',
                      onSelected: (_) async {
                        if (await _confirmDelete(context, detail)) onDeleted();
                      },
                      itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Hapus Rencana'))],
                    ),
                  ],
                ),
              ),
            Expanded(
              child: AsyncStateView(
                loading: detail.loading,
                hasData: plan != null,
                error: detail.error,
                onRetry: detail.load,
                builder: (context) => PlanDetailBody(plan: plan!),
              ),
            ),
          ],
        );
      }),
    );
  }
}

/// Isi hasil rencana tanpa AppBar, dipakai di HP maupun panel kanan tablet.
class PlanDetailBody extends StatelessWidget {
  const PlanDetailBody({super.key, required this.plan});

  final PlanDetail plan;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 12), child: _BudgetCard(plan: plan)),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border, width: 1.4),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: TabBar(
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: AppColors.green,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              labelColor: AppColors.onGreen,
              unselectedLabelColor: AppColors.muted,
              labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
              tabs: const [
                Tab(text: 'Jadwal', height: 38),
                Tab(text: 'Belanja', height: 38),
                Tab(text: 'Gizi', height: 38),
              ],
            ),
          ),
          Expanded(
            child: Builder(builder: (context) {
              final tabs = DefaultTabController.of(context);
              return ListenableBuilder(
                listenable: tabs,
                // Geser kiri/kanan tetap pindah tab seperti TabBarView sebelumnya.
                builder: (context, _) => GestureDetector(
                  onHorizontalDragEnd: (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    if (velocity.abs() < 300) return;
                    tabs.animateTo((tabs.index + (velocity < 0 ? 1 : -1)).clamp(0, tabs.length - 1));
                  },
                  child: TakarAnimatedSwitcher(
                    child: KeyedSubtree(
                      key: ValueKey(tabs.index),
                      child: switch (tabs.index) {
                        0 => _ScheduleTab(plan: plan),
                        1 => _ShoppingTab(plan: plan),
                        _ => _NutritionTab(plan: plan),
                      },
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Emerald Budget Card bergaya Kue Lapis Modern dengan progress bar kuning cerah.
class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.plan});

  final PlanDetail plan;

  @override
  Widget build(BuildContext context) {
    final summary = plan.summary;
    final left = summary.budget - summary.total;
    final within = plan.withinBudget && left >= 0;
    final border = AppColors.emeraldHeroBorder;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: AppColors.emeraldHeroGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: border.a > 0 ? Border.all(color: border, width: 1.5) : null,
        boxShadow: [AppColors.cardShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Belanja',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.86),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: within
                      ? AppColors.yellow
                      : AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  within ? 'Dalam Budget' : 'Melebihi Budget',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: within ? AppColors.yellowInk : AppColors.danger,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: summary.total),
                duration: TakarMotion.of(
                  context,
                  const Duration(milliseconds: 400),
                ),
                curve: TakarMotion.curve,
                builder: (_, value, _) => Text(
                  formatRupiah(value),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '/ ${formatRupiah(summary.budget)}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: summary.budgetUsed.clamp(0, 1).toDouble()),
              duration: TakarMotion.of(context, const Duration(milliseconds: 700)),
              curve: TakarMotion.curve,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 11,
                backgroundColor: Colors.white.withValues(alpha: 0.24),
                color: within ? AppColors.yellow : AppColors.danger,
                semanticsLabel: 'Budget terpakai',
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  left >= 0
                      ? 'Sisa ${formatRupiah(left)}'
                      : 'Lebih ${formatRupiah(-left)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  summary.isDraft ? 'Draft' : 'Tersimpan',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScheduleTab extends StatefulWidget {
  const _ScheduleTab({required this.plan});

  final PlanDetail plan;

  @override
  State<_ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<_ScheduleTab> {
  int _day = 0;

  @override
  Widget build(BuildContext context) {
    final schedule = widget.plan.schedule;
    if (schedule.isEmpty) {
      return Center(child: Text('Jadwal belum tersedia.', style: TextStyle(color: AppColors.muted)));
    }
    final day = schedule[_day.clamp(0, schedule.length - 1)];
    final date = widget.plan.summary.startsOn.add(Duration(days: day.number - 1));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < schedule.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: PlannerPill(
                    label: 'Hari ${schedule[i].number}',
                    selected: i == _day,
                    lime: true,
                    onSelected: () => setState(() => _day = i),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          formatLongDate(date),
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted),
        ),
        const SizedBox(height: 10),
        TakarAnimatedSwitcher(
          child: Column(
            key: ValueKey(day.number),
            children: [
              for (var i = 0; i < day.meals.length; i++) ...[
                StaggeredFadeSlide(
                  index: i,
                  child: _MealCard(dayNumber: day.number, meal: day.meals[i]),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({required this.dayNumber, required this.meal});

  final int dayNumber;
  final PlanMeal meal;

  Future<void> _cook(BuildContext context, PlanDetailProvider detail) async {
    final res = await detail.cookMeal(meal);
    if (!context.mounted) return;
    if (res == null) {
      showAppSnackBar(
        context,
        detail.saveError ?? 'Gagal menandai sudah dimasak.',
        error: true,
      );
      return;
    }
    final msg = res.shortNames.isEmpty
        ? 'Sudah dimasak! Stok dapur diperbarui.'
        : 'Sudah dimasak! Bahan kurang: ${res.shortNames.take(2).join(', ')}.';
    showAppSnackBar(
      context,
      msg,
      success: true,
      actionLabel: 'Urungkan',
      onAction: () => _undoCook(context, detail),
    );
  }

  Future<void> _undoCook(BuildContext context, PlanDetailProvider detail) async {
    final ok = await detail.undoCookMeal(meal);
    if (!context.mounted) return;
    if (!ok) {
      showAppSnackBar(
        context,
        detail.saveError ?? 'Gagal membatalkan status masak.',
        error: true,
      );
      return;
    }
    showAppSnackBar(
      context,
      'Status masak dibatalkan, stok dikembalikan.',
      success: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<PlanDetailProvider?>();
    final isCooking = detail != null && detail.cookingSlotId == meal.slotId && meal.slotId != null;
    final showCookBtn = detail != null &&
        meal.slotId != null &&
        (meal.canCook || (meal.isCooked && meal.canUndo));
    final showSwapBtn = detail != null && !meal.isCooked && meal.type.isNotEmpty;

    return TakarCard(
      padding: const EdgeInsets.all(12),
      onTap: () => openRoute(
        context,
        AppRoutes.resepDetail(meal.recipeCode),
        extra: {
          if (meal.slotId != null) 'mealSlotId': meal.slotId,
          'isCooked': meal.isCooked,
          'canCook': meal.canCook,
          'canUndo': meal.canUndo,
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: RecipeVisual(
                    recipeName: meal.name,
                    photo: meal.photo,
                    compact: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.pinkSoft,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            meal.label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.pinkText,
                            ),
                          ),
                        ),
                        if (meal.isCooked)
                          const StatusPill(
                            label: 'Sudah dimasak',
                            tone: StatusPillTone.safe,
                            icon: Icons.check_circle_rounded,
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      meal.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${formatRupiah(meal.cost)} - ${meal.calories} kkal/porsi',
                      style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
            ],
          ),
          if (showCookBtn || showSwapBtn) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),
            Row(
              children: [
                if (showCookBtn)
                  Expanded(
                    child: meal.isCooked
                        ? OutlinedButton.icon(
                            onPressed: isCooking ? null : () => _undoCook(context, detail),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              foregroundColor: AppColors.green,
                              side: BorderSide(color: AppColors.green, width: 1.3),
                            ),
                            icon: isCooking
                                ? SizedBox.square(
                                    dimension: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.green,
                                    ),
                                  )
                                : const Icon(Icons.undo_rounded, size: 17),
                            label: const Text(
                              'Batal masak',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                          )
                        : FilledButton.icon(
                            onPressed: isCooking ? null : () => _cook(context, detail),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              backgroundColor: AppColors.green,
                              foregroundColor: AppColors.onGreen,
                            ),
                            icon: isCooking
                                ? SizedBox.square(
                                    dimension: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.onGreen,
                                    ),
                                  )
                                : const Icon(Icons.check_circle_outline_rounded, size: 17),
                            label: const Text(
                              'Sudah dimasak',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                          ),
                  ),
                if (showCookBtn && showSwapBtn) const SizedBox(width: 8),
                if (showSwapBtn)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: detail.busy
                          ? null
                          : () => _showSwapMealSheet(
                                context,
                                detail: detail,
                                dayNumber: dayNumber,
                                meal: meal,
                              ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        foregroundColor: AppColors.ink,
                        side: BorderSide(color: AppColors.line, width: 1.3),
                      ),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: const Text(
                        'Ganti Menu',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom sheet "Tukar / Ganti Menu":
/// 1) Muat alternatif (`GET /alternatives/`),
/// 2) Pratinjau dampak budget (`POST /preview/`),
/// 3) Terapkan perubahan (`POST /previews/<id>/apply/`).
class _SwapMealSheet extends StatefulWidget {
  const _SwapMealSheet({required this.dayNumber, required this.meal});

  final int dayNumber;
  final PlanMeal meal;

  @override
  State<_SwapMealSheet> createState() => _SwapMealSheetState();
}

class _SwapMealSheetState extends State<_SwapMealSheet> {
  PlanAlternatives? _alternatives;
  PlanSwapPreview? _preview;
  RecipeAlternative? _selected;
  bool _loadingList = true;
  bool _loadingPreview = false;
  bool _applying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAlternatives();
  }

  Future<void> _loadAlternatives() async {
    setState(() {
      _loadingList = true;
      _error = null;
    });
    try {
      final data = await context.read<PlanDetailProvider>().loadAlternatives(
            day: widget.dayNumber,
            meal: widget.meal.type,
          );
      if (!mounted) return;
      setState(() {
        _alternatives = data;
        _loadingList = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loadingList = false;
      });
    }
  }

  Future<void> _selectAlternative(RecipeAlternative alt) async {
    final alts = _alternatives;
    if (alts == null || _loadingPreview || _applying) return;
    setState(() {
      _selected = alt;
      _preview = null;
      _loadingPreview = true;
      _error = null;
    });
    try {
      final preview = await context.read<PlanDetailProvider>().previewSwap(
            version: alts.version,
            day: widget.dayNumber,
            meal: widget.meal.type,
            recipeCode: alt.recipeCode,
          );
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _loadingPreview = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loadingPreview = false;
      });
    }
  }

  Future<void> _apply() async {
    final preview = _preview;
    if (preview == null || _applying) return;
    setState(() {
      _applying = true;
      _error = null;
    });
    final detail = context.read<PlanDetailProvider>();
    final ok = await detail.applySwapPreview(
      preview.id,
      newBudget: preview.overBudget > 0 ? preview.after : null,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _applying = false;
        _error = detail.saveError ?? 'Gagal mengganti menu. Coba lagi, ya.';
      });
    }
  }

  String _deltaLabel(int delta) {
    if (delta == 0) return 'Sama';
    if (delta < 0) return 'Hemat ${formatRupiah(-delta)}';
    return '+${formatRupiah(delta)}';
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.80;
    final recipes = _alternatives?.recipes ?? const <RecipeAlternative>[];

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ganti Menu ${widget.meal.label}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Saat ini: ${widget.meal.name}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              if (_loadingList)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (recipes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    children: [
                      Text(
                        'Belum ada menu pengganti lain yang sesuai budget & preferensi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: AppColors.muted),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _loadAlternatives,
                        child: const Text('Muat Ulang'),
                      ),
                    ],
                  ),
                )
              else ...[
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: recipes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final alt = recipes[index];
                      final isSelected = _selected?.recipeCode == alt.recipeCode;
                      final tone = alt.delta < 0
                          ? StatusPillTone.safe
                          : alt.delta > 0
                          ? StatusPillTone.warn
                          : StatusPillTone.neutral;
                      return TakarCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        color: isSelected ? AppColors.soft : AppColors.surface,
                        borderColor: isSelected ? AppColors.green : AppColors.border,
                        onTap: () => _selectAlternative(alt),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                alt.name,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusPill(label: _deltaLabel(alt.delta), tone: tone),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                if (_loadingPreview) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.green,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Menghitung pratinjau budget…',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ] else if (_preview != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.sageSoft),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Pratinjau Perubahan',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.green,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Total belanja',
                                style: TextStyle(fontSize: 13, color: AppColors.muted),
                              ),
                            ),
                            Text(
                              '${formatRupiah(_preview!.before)} → ${formatRupiah(_preview!.after)}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                        if (_preview!.overBudget > 0) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Melebihi budget ${formatRupiah(_preview!.overBudget)}. Budget otomatis disesuaikan menjadi ${formatRupiah(_preview!.after)}.',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.warn,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _applying ? null : _apply,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: AppColors.onGreen,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    child: _applying
                        ? SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.onGreen,
                            ),
                          )
                        : const Text('Terapkan Perubahan'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ShoppingTab extends StatefulWidget {
  const _ShoppingTab({required this.plan});

  final PlanDetail plan;

  @override
  State<_ShoppingTab> createState() => _ShoppingTabState();
}

class _ShoppingTabState extends State<_ShoppingTab> {
  final Set<String> _checked = {};
  final Set<String> _expanded = {};

  // Centang disimpan di HP: tab dan halaman ini dibangun ulang setiap kali dibuka.
  // Draft yang diganti memakai id lama dengan versi baru, jadi centang lama tidak boleh ikut.
  static String _keyOf(PlanSummary plan) =>
      'takarkuy.planner.checked.${plan.id}${plan.isDraft ? '.${plan.version}' : ''}';
  String get _storageKey => _keyOf(widget.plan.summary);

  @override
  void initState() {
    super.initState();
    _restoreChecked();
  }

  @override
  void didUpdateWidget(_ShoppingTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Menyimpan draft menghasilkan rencana dengan id baru; centangnya ikut dibawa.
    if (_keyOf(oldWidget.plan.summary) != _storageKey) _storeChecked();
  }

  Future<void> _restoreChecked() async {
    final saved = (await SharedPreferences.getInstance()).getStringList(_storageKey);
    if (saved != null && mounted) setState(() => _checked.addAll(saved));
  }

  Future<void> _toggle(String key) async {
    setState(() {
      if (!_checked.remove(key)) _checked.add(key);
    });
    await _storeChecked();
  }

  Future<void> _storeChecked() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_storageKey, _checked.toList());
  }

  String _grams(num quantity) => quantity == 0
      ? '< 1 g' // server membulatkan ke gram terdekat
      : quantity % 1 == 0
          ? '${quantity.toInt()} g'
          : '${quantity.toStringAsFixed(1)} g';

  List<ShoppingItem> _buyableItems(PlanDetail plan) => [
        for (final group in plan.shoppingGroups)
          for (final item in group.items)
            if (item.ingredientCode.isNotEmpty &&
                !item.addedToPantry &&
                item.gramsToAdd > 0 &&
                item.netCost > 0)
              item,
      ];

  List<ShoppingItem> _selectedBuyableItems(PlanDetail plan) {
    final selected = <ShoppingItem>[];
    for (final group in plan.shoppingGroups) {
      for (final item in group.items) {
        if (item.ingredientCode.isNotEmpty &&
            !item.addedToPantry &&
            item.gramsToAdd > 0 &&
            _checked.contains('${group.name}:${item.name}')) {
          selected.add(item);
        }
      }
    }
    return selected;
  }

  Future<void> _pushToPantry(
    BuildContext context,
    PlanDetailProvider detail,
    List<ShoppingItem> items,
  ) async {
    final count = await detail.addPurchasesToPantry(items);
    if (!context.mounted) return;
    if (count == null) {
      showAppSnackBar(
        context,
        detail.saveError ?? 'Gagal memasukkan belanjaan ke Dapurku.',
        error: true,
      );
      return;
    }
    showAppSnackBar(
      context,
      '$count bahan belanjaan masuk ke Dapurku!',
      success: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final detail = context.watch<PlanDetailProvider?>();
    // Total kartu budget = jumlah net_cost dibulatkan ke atas per Rp500 di server; selisihnya ditampilkan.
    final items = plan.shoppingGroups.fold(0, (sum, group) => sum + group.total);
    final rounding = plan.summary.total - items;
    final buyable = _buyableItems(plan);
    final selectedBuyable = _selectedBuyableItems(plan);
    final toSend = selectedBuyable.isNotEmpty ? selectedBuyable : buyable;
    final showPantryButton =
        detail != null && !plan.summary.isDraft && buyable.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        for (final group in plan.shoppingGroups) ...[
          Builder(
            builder: (context) {
              final isCollapsed = !_expanded.contains(group.name);
              return TakarCard(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  12,
                  isCollapsed ? 12 : 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() {
                        if (!_expanded.remove(group.name)) {
                          _expanded.add(group.name);
                        }
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                group.name,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            Text(
                              '${group.items.length} bahan - ${formatRupiah(group.total)}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.muted,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              isCollapsed
                                  ? Icons.keyboard_arrow_down_rounded
                                  : Icons.keyboard_arrow_up_rounded,
                              size: 22,
                              color: AppColors.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: isCollapsed
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.only(top: 8, right: 4),
                              child: Column(
                                children: [
                                  for (
                                    var i = 0;
                                    i < group.items.length;
                                    i++
                                  ) ...[
                                    if (i > 0)
                                      Divider(
                                        height: 1,
                                        color: AppColors.border,
                                      ),
                                    _ShoppingChecklistRow(
                                      item: group.items[i],
                                      quantityText: _grams(
                                        group.items[i].quantity,
                                      ),
                                      checked:
                                          group.items[i].netCost == 0 ||
                                          group.items[i].addedToPantry ||
                                          _checked.contains(
                                            '${group.name}:${group.items[i].name}',
                                          ),
                                      inPantry: group.items[i].netCost == 0,
                                      addedToPantry: group.items[i].addedToPantry,
                                      onToggle: () => _toggle(
                                        '${group.name}:${group.items[i].name}',
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
        TakarCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            children: [
              if (rounding > 0) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Estimasi (dibulatkan)',
                        style: TextStyle(fontSize: 13.5, color: AppColors.muted),
                      ),
                    ),
                    Text(
                      formatRupiah(rounding),
                      style: TextStyle(fontSize: 13.5, color: AppColors.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          '${plan.itemCount} bahan - ${plan.days} hari',
                          style: TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatRupiah(plan.summary.total),
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showPantryButton) ...[
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: detail.addingToPantry
                ? null
                : () => _pushToPantry(context, detail, toSend),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: AppColors.onGreen,
              minimumSize: const Size.fromHeight(52),
            ),
            icon: detail.addingToPantry
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.onGreen,
                    ),
                  )
                : const Icon(Icons.kitchen_outlined, size: 20),
            label: Text(
              selectedBuyable.isNotEmpty
                  ? 'Masukkan ${selectedBuyable.length} Belanjaan ke Dapurku'
                  : 'Masukkan Belanjaan ke Dapurku',
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ],
    );
  }
}

class _ShoppingChecklistRow extends StatelessWidget {
  const _ShoppingChecklistRow({
    required this.item,
    required this.quantityText,
    required this.checked,
    required this.inPantry,
    this.addedToPantry = false,
    required this.onToggle,
  });

  final ShoppingItem item;
  final String quantityText;
  final bool checked;
  final bool inPantry;
  final bool addedToPantry;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: checked ? AppColors.green : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: checked ? AppColors.green : AppColors.border,
                  width: 1.6,
                ),
              ),
              child: checked
                  ? Icon(Icons.check_rounded, size: 14, color: AppColors.onGreen)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    item.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: checked ? AppColors.muted : AppColors.ink,
                      decoration: checked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  Text(
                    '- $quantityText',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.muted,
                      decoration: checked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (addedToPantry)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.soft,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        'Sudah di Dapur',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.green,
                        ),
                      ),
                    )
                  else if (inPantry)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.soft,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        'Ada di Pantry',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.green,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              formatRupiah(item.netCost),
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: checked ? AppColors.muted : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutritionTab extends StatelessWidget {
  const _NutritionTab({required this.plan});

  final PlanDetail plan;

  static const _labels = ['Energi', 'Protein', 'Karbohidrat', 'Lemak'];
  static const _units = ['kkal', 'protein', 'karbo', 'lemak'];

  @override
  Widget build(BuildContext context) {
    final nutrition = plan.nutrition;
    final mealsPerDay = plan.schedule.isNotEmpty
        ? plan.schedule.first.meals.length
        : 3;

    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          TakarCard(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Rata-rata Gizi Harian / Orang',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Estimasi dari $mealsPerDay× makan per hari',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 4,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: constraints.maxWidth >= 600 ? 4 : 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 10,
                    mainAxisExtent: 180,
                  ),
                  itemBuilder: (_, i) => NutritionRing(
                    label: _labels[i],
                    value: i == 0
                        ? '${nutrition.values[i]}'
                        : '${nutrition.values[i]} g',
                    unit: _units[i],
                    ratio: nutrition.ratios[i],
                    caption:
                        '${nutrition.percents[i]}% dari ${Nutrition.targets[i]} ${i == 0 ? 'kkal' : 'g'}',
                    color: AppColors.nutritionRings[i],
                    track: AppColors.nutritionRingTracks[i],
                  ),
                ),
              ],
            ),
          ),
          if (plan.schedule.isNotEmpty) ...[
            const SizedBox(height: 12),
            TakarCard(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Ringkasan per Hari',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < plan.schedule.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: AppColors.border),
                    _DailyNutritionRow(day: plan.schedule[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DailyNutritionRow extends StatelessWidget {
  const _DailyNutritionRow({required this.day});

  final PlanDay day;

  @override
  Widget build(BuildContext context) {
    final totalKcal = day.meals.fold<int>(0, (sum, meal) => sum + meal.calories);
    final (badgeLabel, tone) = totalKcal >= 1200
        ? ('Seimbang', StatusPillTone.safe)
        : totalKcal >= 750
        ? ('Cukup', StatusPillTone.safe)
        : ('Ringan', StatusPillTone.neutral);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(fontSize: 13.5, color: AppColors.muted),
                children: [
                  TextSpan(
                    text: 'Hari ${day.number}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  TextSpan(
                    text: ' - $totalKcal kkal - ${day.meals.length} menu',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          StatusPill(label: badgeLabel, tone: tone),
        ],
      ),
    );
  }
}

class _SaveSheet extends StatefulWidget {
  const _SaveSheet();

  @override
  State<_SaveSheet> createState() => _SaveSheetState();
}

class _SaveSheetState extends State<_SaveSheet> {
  late final PlanDetailProvider _detail = context.read<PlanDetailProvider>();
  late final _title = TextEditingController(text: _detail.plan!.summary.title);
  late DateTime _startsOn = _detail.plan!.summary.startsOn;

  /// Diambil sekali agar judul lembar tidak berganti saat menutup setelah draft tersimpan.
  late final String _heading = _saveLabel(_detail.plan!);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _startsOn.isBefore(today) ? today : _startsOn,
      // Server hanya menerima hari ini sampai MAX_START_DAYS (apps/planner/services.py) ke depan.
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
    );
    if (picked != null) setState(() => _startsOn = picked);
  }

  Future<void> _save() async {
    if (await _detail.save(title: _title.text, startsOn: _startsOn) && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<PlanDetailProvider>();
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_heading, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            maxLength: PlanDetailProvider.maxTitle,
            decoration: InputDecoration(labelText: 'Judul rencana', errorText: detail.saveError),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text('Mulai ${formatLongDate(_startsOn)}'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(64, 50)),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: AppColors.onGreen,
                    minimumSize: const Size(64, 50),
                  ),
                  onPressed: detail.busy ? null : _save,
                  child: detail.busy
                      ? SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onGreen),
                        )
                      : const Text('Simpan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
