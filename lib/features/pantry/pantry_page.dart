import '../../core/theme/app_colors.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';

import 'data/pantry_models.dart';
import 'data/pantry_repository.dart';
import 'providers/pantry_provider.dart';
import 'screens/edit_item.dart';
import 'screens/input_manual.dart';
import 'screens/scan_receipt.dart';
import 'widgets/filter_modal.dart';
import 'widgets/input_modal.dart';
import 'widgets/pantry_card.dart';
import 'widgets/search_modal.dart';

// Model & enum pindah ke data/pantry_models.dart; export ini menjaga import lama tetap jalan.
export 'data/pantry_models.dart';

const _ink = Color(0xFF292929);

TextStyle _inter(double size, double height, FontWeight weight, {Color color = _ink}) => TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      color: color,
      leadingDistribution: TextLeadingDistribution.even,
    );

/// Halaman Stok Dapur (Modul 2): daftar stok dari API, tambah, ubah, dan hapus.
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
        repository ?? PantryRepository(context.read<ApiClient?>() ?? ApiClient()),
        clock: clock,
      )..load(),
      child: const _PantryView(),
    );
  }
}

class _PantryView extends StatefulWidget {
  const _PantryView();

  @override
  State<_PantryView> createState() => _PantryViewState();
}

class _PantryViewState extends State<_PantryView> {
  String? _expandedId; // id kartu yang sedang terbuka (hanya satu)

  /// Pesan gagal dari Provider ditampilkan sekali sebagai SnackBar merah.
  void _showActionError(PantryProvider pantry) {
    final message = pantry.actionError;
    if (message == null) return;
    pantry.clearActionError();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showAppSnackBar(context, message, error: true);
    });
  }

  void _deleteWithUndo(PantryProvider pantry, PantryItem it) {
    pantry.deleteWithUndo(it);
    setState(() => _expandedId = null); // tutup kartu yang terbuka

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${it.name} dihapus'),
          duration: pantry.undoWindow,
          action: SnackBarAction(
            label: 'Batal',
            onPressed: () => pantry.undoDelete(it.id),
          ),
        ),
      );
  }

  Widget _swipeDeleteBackground() => Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: AppColors.danger,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      );

  @override
  Widget build(BuildContext context) {
    final pantry = context.watch<PantryProvider>();
    _showActionError(pantry);
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(title: Text('Stok Dapur', style: _inter(22, 28, FontWeight.w600))),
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
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (pantry.offline) ...[
            _offlineBanner(),
            const SizedBox(height: 8),
          ],
          _addBar(pantry),
          const SizedBox(height: 8),
          _searchField(pantry),
          const SizedBox(height: 8),
          _filterChip(pantry),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: _button('Urut: ${pantry.sort.label}', pantry.toggleSort),
          ),
          const SizedBox(height: 16),
          _countRow(items.length),
          const SizedBox(height: 16),
          if (pantry.items.isEmpty)
            Text('Stok masih kosong. Tekan "+ Tambah bahan" untuk mulai.', style: _inter(14, 20, FontWeight.w400))
          else if (items.isEmpty)
            Text('Tidak ada bahan yang cocok.', style: _inter(14, 20, FontWeight.w400))
          else
            for (final it in items) ...[
              Dismissible(
                key: ValueKey(it.id),
                direction: DismissDirection.endToStart,
                background: _swipeDeleteBackground(),
                onDismissed: (_) => _deleteWithUndo(pantry, it),
                child: PantryCard(
                  name: it.name,
                  quantity: it.quantityLabel,
                  expiry: it.expiryLabel(pantry.today),
                  category: it.category,
                  location: it.location,
                  expiryDate: it.expiryDateLabel ?? 'Tanggal belum diketahui',
                  expanded: _expandedId == it.id,
                  onToggle: () => setState(() => _expandedId = _expandedId == it.id ? null : it.id),
                  onEdit: () => _edit(it),
                ),
              ),
              const SizedBox(height: 16),
            ],
        ],
      ),
    );
  }

  Widget _offlineBanner() => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3E0),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          'Tidak ada koneksi. Menampilkan data terakhir yang tersimpan.',
          style: _inter(13, 19, FontWeight.w500),
        ),
      );

  /// Buka form Edit bahan; hasilnya dikirim ke Provider (simpan) atau dihapus dengan Batal.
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
    if (result == null || !mounted) return; // Batal / Kembali

    if (result['action'] == 'delete') {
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
    // Kalau gagal, pesan error sudah ditampilkan lewat _showActionError.
    if (ok && mounted) showAppSnackBar(context, '${updated.name} diperbarui');
  }

  /// Buka form tambah (struk atau manual), lalu kirim hasilnya ke Provider.
  Future<void> _add(PantryProvider pantry, Widget page, {required bool manual}) async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (result == null || !mounted) return;
    final payload = manual ? {'source': 'manual', 'items': [result]} : result;
    final ok = await pantry.add(payload);
    if (ok && mounted) showAppSnackBar(context, 'Bahan ditambahkan');
  }

  // --- Tombol "+ Tambah bahan" -> modal -> form scan / manual -----------------
  Widget _addBar(PantryProvider pantry) => _button(
        '+ Tambah bahan',
        () => showAddItemSheet(
          context,
          onScan: () => _add(pantry, const ScanReceiptPage(), manual: false),
          onManual: () => _add(pantry, const InputManualPage(), manual: true),
        ),
        primary: true,
        height: 46,
      );

  // --- Cari bahan: tinggi 48, putih, garis #A6A6A6 -------------------------
  Widget _searchField(PantryProvider pantry) => Material(
        color: const Color(0xFFFFFFFF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: Color(0xFFA6A6A6)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => showSearchStockModal(
            context,
            items: pantry.items,
            today: pantry.today,
            onEdit: _edit,
          ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerLeft,
            child: Text('Cari nama bahan…', style: _inter(14, 20, FontWeight.w400, color: const Color(0xFF616161))),
          ),
        ),
      );

  // --- Chip dropdown "Semua stok": #F0F0F0, radius 22 ----------------------
  Widget _filterChip(PantryProvider pantry) => Material(
        color: const Color(0xFFF0F0F0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFA6A6A6)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () async {
            final picked = await showExpiryFilterSheet(
              context,
              currentFilter: pantry.filter,
              countFor: pantry.countFor,
            );
            if (picked != null) pantry.setFilter(picked);
          },
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    pantry.filter.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(14, 20, FontWeight.w500),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.keyboard_arrow_down, size: 16, color: _ink),
              ],
            ),
          ),
        ),
      );

  // --- "N bahan · Ketuk bahan untuk detail" ---------------------------------
  Widget _countRow(int n) => Text.rich(
        TextSpan(children: [
          TextSpan(text: '$n', style: _inter(13, 19, FontWeight.w600)),
          TextSpan(text: ' bahan · Ketuk bahan untuk detail', style: _inter(13, 19, FontWeight.w400)),
        ]),
      );
}

/// Tombol .btn--primary (isi #333333) / .btn--secondary (putih + garis #A6A6A6).
Widget _button(
  String label,
  VoidCallback onPressed, {
  bool primary = false,
  double height = 48,
}) {
  final radius = BorderRadius.circular(10);
  return Material(
    color: primary ? const Color(0xFF333333) : const Color(0xFFFFFFFF),
    shape: RoundedRectangleBorder(
      borderRadius: radius,
      side: primary ? BorderSide.none : const BorderSide(color: Color(0xFFA6A6A6)),
    ),
    child: InkWell(
      onTap: onPressed,
      borderRadius: radius,
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        alignment: Alignment.center,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: _inter(15, 22, FontWeight.w600, color: primary ? const Color(0xFFFFFFFF) : _ink),
        ),
      ),
    ),
  );
}