import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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

import 'data/pantry_models.dart';
import 'data/pantry_repository.dart';
import 'providers/pantry_provider.dart';
import 'screens/edit_item.dart';
import 'screens/input_manual.dart';
import 'screens/scan_receipt.dart';
import 'widgets/movements_sheet.dart';
import 'widgets/pantry_card.dart';
import 'widgets/pantry_recipes_sheet.dart';
import 'widgets/search_modal.dart';

// Model & enum pindah ke data/pantry_models.dart; export ini menjaga import lama tetap jalan.
export 'data/pantry_models.dart';

/// Halaman Stok Dapur (Modul 2): daftar stok dari API, tambah (Pindai Struk / Input Manual),
/// filter kedaluwarsa, ide menu, riwayat pergerakan, ubah, dan hapus dengan Batal.
class PantryPage extends StatelessWidget {
  const PantryPage({super.key, this.repository, this.clock});

  /// Untuk tes: server palsu dan tanggal tetap. Kosongkan untuk memakai API sungguhan.
  final PantryRepository? repository;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      // ApiClient bisa tidak ada saat halaman dibuka dari layar yang dites sendirian.
      create: (context) => PantryProvider(
        repository ??
            PantryRepository(context.read<ApiClient?>() ?? ApiClient()),
        clock: clock,
      )..load(),
      child: _PantryView(hasInjectedRepository: repository != null),
    );
  }
}

class _PantryView extends StatefulWidget {
  const _PantryView({required this.hasInjectedRepository});

  final bool hasInjectedRepository;

  @override
  State<_PantryView> createState() => _PantryViewState();
}

class _PantryViewState extends State<_PantryView> {
  String? _expandedId;

  void _showActionError(PantryProvider pantry) {
    final message = pantry.actionError;
    if (message == null) return;
    pantry.clearActionError();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showAppSnackBar(context, message, error: true);
    });
  }

  StatusPillTone _toneFor(PantryItem item, DateTime today) =>
      switch (item.effectiveExpiryStatus(today)) {
        'expired' => StatusPillTone.danger,
        'soon' => StatusPillTone.warn,
        'ok' => StatusPillTone.safe,
        _ => StatusPillTone.neutral,
      };

  void _deleteWithUndo(PantryProvider pantry, PantryItem it) {
    pantry.deleteWithUndo(it);
    setState(() {
      if (_expandedId == it.id) _expandedId = null;
    });
    showAppSnackBar(
      context,
      '${it.name} dihapus',
      actionLabel: 'Batal',
      onAction: () => pantry.undoDelete(it.id),
    );
  }

  Widget _swipeDeleteBackground() => Container(
    alignment: Alignment.centerRight,
    padding: const EdgeInsets.only(right: 24),
    decoration: BoxDecoration(
      color: AppColors.danger,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Icon(Icons.delete_outline, color: AppColors.surface),
  );

  Future<void> _edit(PantryItem it) async {
    final pantry = context.read<PantryProvider>();
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => EditItemPage(
          name: it.name,
          quantity: it.quantity,
          unit: it.unit,
          category: it.category,
          location: it.location,
          expiresOn: it.expiresOn,
        ),
      ),
    );
    if (result == null || !mounted) return;

    if (result['action'] == 'delete') {
      _deleteWithUndo(pantry, it);
      return;
    }

    final updated = it.edited(
      name: result['name'] as String,
      quantity: (result['quantity'] as num).toDouble(),
      unit: result['unit'] as String,
      category: result['category'] as String,
      location: result['location'] as String,
      expiresOn: result['expiresOn'] as DateTime?,
    );
    final ok = await pantry.update(updated);
    if (ok && mounted) showAppSnackBar(context, '${updated.name} diperbarui');
  }

  Future<void> _openScan(PantryProvider pantry) async {
    final router = GoRouter.maybeOf(context);
    if (!widget.hasInjectedRepository && router != null) {
      await router.push(AppRoutes.pantryScan);
      if (mounted) await pantry.load();
      return;
    }
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => ScanReceiptPage(
          repository: pantry.repository,
          returnPayloadOnly: true,
        ),
      ),
    );
    if (result == null || !mounted) return;
    final ok = await pantry.add(result);
    if (ok && mounted) showAppSnackBar(context, 'Bahan ditambahkan');
  }

  Future<void> _openManual(PantryProvider pantry) async {
    final router = GoRouter.maybeOf(context);
    if (!widget.hasInjectedRepository && router != null) {
      await router.push(AppRoutes.pantryManual);
      if (mounted) await pantry.load();
      return;
    }
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => const InputManualPage(returnPayloadOnly: true),
      ),
    );
    if (result == null || !mounted) return;
    final ok = await pantry.add({
      'source': 'manual',
      'items': [result],
    });
    if (ok && mounted) showAppSnackBar(context, 'Bahan ditambahkan');
  }

  void _openMovements(PantryProvider pantry, PantryItem item) {
    showPantryMovementsSheet(
      context,
      itemName: item.name,
      loadMovements: () => pantry.loadMovements(item.id),
    );
  }

  void _openRecipeIdeas(PantryProvider pantry) {
    showPantryRecipesSheet(
      context,
      loadRecipes: (servings) => pantry.loadRecipeMatches(servings: servings),
      onSelectRecipe: (code) => openRoute(context, AppRoutes.resepDetail(code)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pantry = context.watch<PantryProvider>();
    _showActionError(pantry);
    return Scaffold(
      appBar: AppBar(title: const Text('Stok Dapur')),
      body: SafeArea(
        child: AsyncStateView(
          loading: pantry.loading,
          hasData: pantry.items.isNotEmpty,
          error: pantry.error,
          onRetry: pantry.load,
          builder: (_) => _content(pantry),
        ),
      ),
    );
  }

  Widget _content(PantryProvider pantry) {
    final items = pantry.visible;
    return RefreshIndicator(
      onRefresh: pantry.load,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 108),
            children: [
              if (pantry.offline) ...[
                _offlineBanner(),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _openScan(pantry),
                      icon: const Icon(
                        Icons.document_scanner_outlined,
                        size: 18,
                      ),
                      label: const Text(
                        'Pindai Struk',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openManual(pantry),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text(
                        'Input Manual',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _searchPill(pantry),
              const SizedBox(height: 12),
              _filterPills(pantry),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: pantry.toggleSort,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.swap_vert, size: 18),
                      label: Text(
                        'Urut: ${pantry.sort.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.tonalIcon(
                    onPressed: () => _openRecipeIdeas(pantry),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.soft,
                      foregroundColor: AppColors.green,
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                    label: const Text(
                      'Ide Menu →',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _countRow(items.length),
              const SizedBox(height: 12),
              // Kunci = filter aktif: ganti filter memicu transisi, hapus/ubah item tidak.
              TakarAnimatedSwitcher(
                child: Column(
                  key: ValueKey(pantry.filter),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (pantry.items.isEmpty)
                      TakarCard(
                        child: Column(
                          children: [
                            Icon(
                              Icons.kitchen_outlined,
                              size: 36,
                              color: AppColors.muted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Stok masih kosong. Pindai struk atau tekan "Input Manual" untuk mulai.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (items.isEmpty)
                      TakarCard(
                        child: Text(
                          'Tidak ada bahan yang cocok dengan filter ini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.muted,
                          ),
                        ),
                      )
                    else
                      for (final (i, it) in items.indexed) ...[
                        Dismissible(
                          key: ValueKey(it.id),
                          direction: DismissDirection.endToStart,
                          background: _swipeDeleteBackground(),
                          onDismissed: (_) => _deleteWithUndo(pantry, it),
                          child: StaggeredFadeSlide(
                            index: i,
                            child: PantryCard(
                              name: it.name,
                              quantity: it.shortQuantityLabel,
                              expiry: it.expiryLabel(pantry.today),
                              expiryTone: _toneFor(it, pantry.today),
                              category: it.category,
                              location: it.location,
                              expiryDate:
                                  it.expiryDateLabel ??
                                  'Tanggal belum diketahui',
                              expanded: _expandedId == it.id,
                              onToggle: () => setState(
                                () => _expandedId = _expandedId == it.id
                                    ? null
                                    : it.id,
                              ),
                              onEdit: () => _edit(it),
                              onMovements: () => _openMovements(pantry, it),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _offlineBanner() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.warnSoft,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.warn.withValues(alpha: 0.3)),
    ),
    child: Row(
      children: [
        Icon(Icons.wifi_off, size: 18, color: AppColors.warn),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Tidak ada koneksi. Menampilkan data terakhir yang tersimpan.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.warn,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _searchPill(PantryProvider pantry) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      side: BorderSide(color: AppColors.border),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      onTap: () => showSearchStockModal(
        context,
        items: pantry.items,
        today: pantry.today,
        onEdit: _edit,
        onMovements: (it) => _openMovements(pantry, it),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(Icons.search, size: 20, color: AppColors.muted),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Cari nama bahan…',
                style: TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _filterPills(PantryProvider pantry) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (var i = 0; i < StockFilter.values.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Builder(
            builder: (_) {
              final f = StockFilter.values[i];
              final selected = pantry.filter == f;
              final count = pantry.countFor(f);
              return ChoiceChip(
                label: Text('${f.label} ($count)'),
                selected: selected,
                showCheckmark: false,
                selectedColor: AppColors.green,
                backgroundColor: AppColors.surface,
                side: BorderSide(
                  color: selected ? AppColors.green : AppColors.border,
                ),
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? AppColors.surface : AppColors.ink,
                ),
                onSelected: (_) => pantry.setFilter(f),
              );
            },
          ),
        ],
      ],
    ),
  );

  Widget _countRow(int n) => Text.rich(
    TextSpan(
      style: TextStyle(fontSize: 13, color: AppColors.muted),
      children: [
        TextSpan(
          text: '$n',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        const TextSpan(text: ' bahan · Ketuk kartu untuk tanggal kedaluwarsa'),
      ],
    ),
  );
}
