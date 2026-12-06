import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_navigation.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/plan_models.dart';
import '../data/planner_repository.dart';
import '../planner_format.dart';
import '../providers/plan_detail_provider.dart';
import '../widgets/nutrition_ring.dart';
import '../widgets/planner_pill.dart';

/// Halaman hasil rencana: ringkasan budget, tab Jadwal/Belanja/Gizi, simpan, dan hapus.
/// Ditutup dengan `Navigator.pop(context, true)` setelah rencana dihapus.
class PlanDetailPage extends StatelessWidget {
  const PlanDetailPage({super.key, required this.planId});

  final String planId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          PlanDetailProvider(PlannerRepository(context.read<ApiClient?>() ?? ApiClient()), planId: planId)..load(),
      child: const _PlanDetailScaffold(),
    );
  }
}

/// Meminta konfirmasi lalu menghapus rencana; true bila terhapus. Dipakai halaman HP dan panel tablet.
Future<bool> _confirmDelete(BuildContext context, PlanDetailProvider detail) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Hapus rencana ini?'),
      content: const Text('Jadwal dan daftar belanjanya ikut terhapus. Stok Pantry tidak berubah.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  if (yes != true || !context.mounted) return false;
  if (await detail.delete()) return true;
  if (context.mounted) showAppSnackBar(context, detail.saveError ?? 'Rencana gagal dihapus.', error: true);
  return false;
}

/// Membuka lembar simpan judul dan tanggal untuk rencana yang sudah dimuat; true bila tersimpan.
/// Setelah draft disimpan, `detail.planId` berisi id baru dari server.
Future<bool> showPlanSaveSheet(BuildContext context, PlanDetailProvider detail) async {
  // Pesan gagal dari percobaan sebelumnya tidak boleh muncul lagi saat lembar dibuka ulang.
  detail.saveError = null;
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (_) => ChangeNotifierProvider.value(value: detail, child: const _SaveSheet()),
  );
  if (saved == true && context.mounted) showAppSnackBar(context, 'Rencana tersimpan.');
  return saved == true;
}

String _saveLabel(PlanDetail plan) => plan.summary.isDraft ? 'Simpan rencana' : 'Ubah judul & tanggal';

StatusPill _statusPill(PlanDetail plan) => StatusPill(
      label: plan.summary.isDraft ? 'Draft' : 'Tersimpan',
      tone: plan.summary.isDraft ? StatusPillTone.warn : StatusPillTone.safe,
    );

class _PlanDetailScaffold extends StatelessWidget {
  const _PlanDetailScaffold();

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<PlanDetailProvider>();
    final plan = detail.plan;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text(plan?.summary.title ?? 'Rencana'),
        actions: [
          if (plan != null) ...[
            Center(child: _statusPill(plan)),
            PopupMenuButton<String>(
              tooltip: 'Pilihan lain',
              onSelected: (_) async {
                if (await _confirmDelete(context, detail) && context.mounted) Navigator.pop(context, true);
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Hapus rencana'))],
            ),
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
      bottomNavigationBar: plan == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: AppColors.surface,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: detail.busy ? null : () => showPlanSaveSheet(context, detail),
                  child: Text(_saveLabel(plan), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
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
      create: (context) =>
          PlanDetailProvider(PlannerRepository(context.read<ApiClient?>() ?? ApiClient()), planId: planId)..load(),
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
                        foregroundColor: AppColors.surface,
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
                      itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Hapus rencana'))],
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
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: TabBar(
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(AppRadius.pill)),
              labelColor: AppColors.surface,
              unselectedLabelColor: AppColors.muted,
              labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              tabs: const [Tab(text: 'Jadwal', height: 44), Tab(text: 'Belanja', height: 44), Tab(text: 'Gizi', height: 44)],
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

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.plan});

  final PlanDetail plan;

  @override
  Widget build(BuildContext context) {
    final summary = plan.summary;
    final left = summary.budget - summary.total;
    final within = plan.withinBudget && left >= 0;
    return TakarCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Total belanja',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.muted)),
              ),
              StatusPill(
                label: within ? 'Dalam budget' : 'Melebihi budget',
                tone: within ? StatusPillTone.safe : StatusPillTone.danger,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(formatRupiah(summary.total),
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink)),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('/ ${formatRupiah(summary.budget)}',
                    style: TextStyle(fontSize: 14, color: AppColors.muted)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: summary.budgetUsed.clamp(0, 1).toDouble()),
              duration: TakarMotion.of(context, const Duration(milliseconds: 700)),
              curve: TakarMotion.curve,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                backgroundColor: AppColors.soft,
                color: within ? AppColors.green : AppColors.danger,
                semanticsLabel: 'Budget terpakai',
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(left >= 0 ? 'Sisa ${formatRupiah(left)}' : 'Lebih ${formatRupiah(-left)}',
              style: TextStyle(fontSize: 13, color: AppColors.muted)),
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
        Text(formatLongDate(date), style: TextStyle(fontSize: 13, color: AppColors.muted)),
        const SizedBox(height: 10),
        TakarAnimatedSwitcher(
          child: Column(
            key: ValueKey(day.number),
            children: [
              for (var i = 0; i < day.meals.length; i++) ...[
                StaggeredFadeSlide(index: i, child: _MealCard(meal: day.meals[i])),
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
  const _MealCard({required this.meal});

  final PlanMeal meal;

  @override
  Widget build(BuildContext context) {
    return TakarCard(
      padding: const EdgeInsets.all(12),
      onTap: () => openRoute(context, AppRoutes.resepDetail(meal.recipeCode)),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(AppRadius.inset)),
            child: Icon(Icons.soup_kitchen_outlined, color: AppColors.green),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meal.label,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.green)),
                const SizedBox(height: 2),
                Text(meal.name,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.3)),
                const SizedBox(height: 2),
                Text('${formatRupiah(meal.cost)} · ${meal.calories} kkal/porsi',
                    style: TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
    );
  }
}

class _ShoppingTab extends StatelessWidget {
  const _ShoppingTab({required this.plan});

  final PlanDetail plan;

  String _grams(num quantity) => quantity % 1 == 0 ? '${quantity.toInt()} g' : '${quantity.toStringAsFixed(1)} g';

  @override
  Widget build(BuildContext context) {
    // Total kartu budget = jumlah net_cost dibulatkan ke atas per Rp500 di server; selisihnya ditampilkan.
    final items = plan.shoppingGroups.fold(0, (sum, group) => sum + group.total);
    final rounding = plan.summary.total - items;
    final strong = TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        Text('Daftar belanja', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
        Text('${plan.itemCount} bahan · ${plan.days} hari', style: TextStyle(fontSize: 13, color: AppColors.muted)),
        const SizedBox(height: 10),
        TakarCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final group in plan.shoppingGroups)
                ExpansionTile(
                  shape: const Border(),
                  title: Text(group.name, style: strong),
                  subtitle: Text('${group.items.length} bahan', style: TextStyle(color: AppColors.muted)),
                  trailing: Text(formatRupiah(group.total), style: strong),
                  children: [
                    for (final item in group.items)
                      ListTile(
                        dense: true,
                        title: Text(item.name, style: TextStyle(fontSize: 14, color: AppColors.ink)),
                        subtitle: Text(_grams(item.quantity), style: TextStyle(fontSize: 13, color: AppColors.muted)),
                        trailing: Text(formatRupiah(item.netCost), style: TextStyle(fontSize: 14, color: AppColors.ink)),
                      ),
                  ],
                ),
              if (rounding > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Pembulatan estimasi', style: TextStyle(fontSize: 14, color: AppColors.muted)),
                      ),
                      Text(formatRupiah(rounding), style: TextStyle(fontSize: 14, color: AppColors.muted)),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Total', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    ),
                    Text(formatRupiah(plan.summary.total),
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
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
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          TakarCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Gizi per hari', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
                Text('Dibanding acuan harian yang dipakai web',
                    style: TextStyle(fontSize: 13, color: AppColors.muted)),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: constraints.maxWidth >= 600 ? 4 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.74,
                  children: [
                    for (var i = 0; i < 4; i++)
                      NutritionRing(
                        label: _labels[i],
                        value: i == 0 ? '${nutrition.values[i]}' : '${nutrition.values[i]} g',
                        unit: _units[i],
                        ratio: nutrition.ratios[i],
                        caption: '${nutrition.percents[i]}% dari ${Nutrition.targets[i]} ${i == 0 ? 'kkal' : 'g'}',
                        color: AppColors.nutritionRings[i],
                        track: AppColors.nutritionRingTracks[i],
                      ),
                  ],
                ),
              ],
            ),
          ),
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
    if (await _detail.save(title: _title.text, startsOn: _startsOn) && mounted) Navigator.pop(context, true);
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
          const SizedBox(height: 4),
          Text('Rencana tersimpan muncul di Rencana Makan dan bisa dibuka lagi di web.',
              style: TextStyle(fontSize: 14, color: AppColors.muted)),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            maxLength: PlanDetailProvider.maxTitle,
            decoration: InputDecoration(labelText: 'Judul rencana', errorText: detail.saveError),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text('Mulai ${formatLongDate(_startsOn)}'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: AppColors.surface,
                    minimumSize: const Size(64, 48),
                  ),
                  onPressed: detail.busy ? null : _save,
                  child: detail.busy
                      ? SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.surface),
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
