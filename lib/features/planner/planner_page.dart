import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/utils/debouncer.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';

import 'data/plan_models.dart';
import 'data/planner_repository.dart';
import 'providers/plan_detail_provider.dart';
import 'providers/planner_provider.dart';
import 'screens/create_plan_page.dart';
import 'screens/plan_detail_page.dart';
import 'widgets/plan_card.dart';
import 'widgets/planner_pill.dart';

/// Halaman Planner (Modul 1): daftar "Rencana Makan" dari API, bergaya order-card.
class PlannerPage extends StatelessWidget {
  const PlannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      // ApiClient bisa tidak ada saat halaman dibuka dari layar yang dites sendirian.
      create: (context) => PlannerProvider(
        PlannerRepository(context.read<ApiClient?>() ?? ApiClient()),
      )..load(),
      child: const _PlannerView(),
    );
  }
}

class _PlannerView extends StatefulWidget {
  const _PlannerView();

  @override
  State<_PlannerView> createState() => _PlannerViewState();
}

class _PlannerViewState extends State<_PlannerView> {
  /// Mulai lebar ini (tablet atau browser lebar) daftar dan hasil tampil berdampingan.
  static const _wideBreakpoint = 840.0;
  static const _filters = [(PlanFilter.all, 'Semua'), (PlanFilter.saved, 'Tersimpan'), (PlanFilter.draft, 'Draft')];

  final _debouncer = Debouncer();
  bool _wide = false;
  bool? _wasVisible;

  /// Rencana yang terbuka di panel kanan saat tampilan lebar.
  String? _selected;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (_wasVisible == false && visible) {
      final planner = context.read<PlannerProvider>();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) planner.load(silent: true);
      });
    }
    _wasVisible = visible;
  }

  @override
  void dispose() {
    _debouncer.dispose();
    super.dispose();
  }

  /// Membuka form rencana baru; rencana yang berhasil dibuat langsung dibuka di halaman hasil.
  Future<void> _create(PlannerProvider planner) async {
    final router = GoRouter.maybeOf(context);
    final plan = router != null
        ? await router.push<PlanDetail>(AppRoutes.plannerNew)
        : await Navigator.push<PlanDetail>(
            context,
            MaterialPageRoute(builder: (_) => const CreatePlanPage()),
          );
    if (plan == null || !mounted) return;
    await planner.load();
    if (mounted) await _open(planner, plan.summary.id);
  }

  /// Membuka hasil rencana, lalu memuat ulang daftar karena judul, status, atau keberadaannya bisa berubah.
  /// Di tampilan lebar, hasil dibuka di panel kanan tanpa pindah halaman.
  Future<void> _open(PlannerProvider planner, String id) async {
    if (_wide) {
      setState(() => _selected = id);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push<bool>(AppRoutes.plannerDetail(id));
    } else {
      await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => PlanDetailPage(planId: id)),
      );
    }
    if (mounted) await planner.load();
  }

  void _delete(PlannerProvider planner, PlanSummary plan) {
    // Panel kanan tidak boleh tetap menampilkan rencana yang baru dihapus.
    if (_selected == plan.id) setState(() => _selected = null);
    planner.deleteWithUndo(plan);
    showAppSnackBar(
      context,
      'Rencana dihapus.',
      actionLabel: 'Batal',
      onAction: () => planner.undoDelete(plan.id),
    );
  }

  /// Tombol "Simpan" di kartu draft: memuat detailnya lalu membuka lembar simpan yang sama dengan halaman hasil.
  Future<void> _save(PlannerProvider planner, PlanSummary plan) async {
    final detail = PlanDetailProvider(
      PlannerRepository(context.read<ApiClient?>() ?? ApiClient()),
      planId: plan.id,
    );
    await detail.load();
    if (!mounted) return;
    if (detail.plan == null) {
      showAppSnackBar(context, detail.error ?? 'Rencana gagal dimuat.', error: true);
      return;
    }
    if (await showPlanSaveSheet(context, detail) && mounted) {
      // Draft yang disimpan mendapat id baru dari server.
      if (_selected == plan.id) setState(() => _selected = detail.planId);
      await planner.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final planner = context.watch<PlannerProvider>();
    final actionError = planner.actionError;
    if (actionError != null) {
      planner.clearActionError();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showAppSnackBar(context, actionError, error: true);
      });
    }
    final plans = planner.visiblePlans;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            _wide = constraints.maxWidth >= _wideBreakpoint;
            final list = _listPane(planner, plans);
            if (!_wide) return list;
            final selected = _selected;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 400, child: list),
                VerticalDivider(width: 1, color: AppColors.border),
                Expanded(
                  child: selected == null
                      ? Center(
                          child: Text(
                            'Pilih rencana untuk melihat hasilnya.',
                            style: TextStyle(fontSize: 15, color: AppColors.muted),
                          ),
                        )
                      : PlanDetailPane(
                          key: ValueKey(selected),
                          planId: selected,
                          onChanged: (id) {
                            // Menyimpan draft menghasilkan id baru; panel kanan ikut pindah ke id itu.
                            setState(() => _selected = id);
                            planner.load();
                          },
                          onDeleted: () {
                            setState(() => _selected = null);
                            planner.load();
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _listPane(PlannerProvider planner, List<PlanSummary> plans) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rencana Makan',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Jadwal masak & belanja sesuai anggaranmu.',
                          style: TextStyle(fontSize: 13.5, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: AppColors.surface,
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        shape: const StadiumBorder(),
                        elevation: 2,
                        shadowColor: AppColors.green.withValues(alpha: 0.25),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.1,
                        ),
                      ),
                      onPressed: () => _create(planner),
                      child: const Text('+ Buat'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (filter, label) in _filters)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: PlannerPill(
                          label: label,
                          selected: planner.filter == filter,
                          onSelected: () => planner.setFilter(filter),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (query) => _debouncer.run(() => planner.search(query)),
                decoration: const InputDecoration(
                  hintText: 'Cari judul rencana',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              if (planner.offline) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warnSoft,
                    borderRadius: BorderRadius.circular(AppRadius.inset),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off_outlined, color: AppColors.warn, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Offline: menampilkan daftar terakhir yang tersimpan di HP.',
                          style: TextStyle(color: AppColors.warn, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: AsyncStateView(
            loading: planner.loading,
            hasData: planner.plans.isNotEmpty,
            error: planner.error,
            onRetry: planner.load,
            empty: plans.isEmpty,
            emptyMessage: planner.plans.isEmpty ? 'Belum ada rencana tersimpan.' : 'Tidak ada rencana yang cocok.',
            builder: (context) => RefreshIndicator(
              onRefresh: planner.load,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
                itemCount: plans.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final plan = plans[index];
                  return StaggeredFadeSlide(
                    key: ValueKey(plan.id),
                    index: index,
                    child: Dismissible(
                      key: ValueKey(plan.id),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => _delete(planner, plan),
                      background: const _DeleteBackground(),
                      child: PlanCard(
                        plan: plan,
                        selected: _wide && plan.id == _selected,
                        onTap: () => _open(planner, plan.id),
                        onSave: () => _save(planner, plan),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 22),
      decoration: BoxDecoration(
        color: AppColors.danger,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delete_outline, color: AppColors.surface),
          SizedBox(width: 8),
          Text('Hapus', style: TextStyle(color: AppColors.surface, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
