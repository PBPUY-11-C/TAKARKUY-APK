import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/utils/debouncer.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';

import '../data/pantry_models.dart';
import 'pantry_card.dart';

/// Modal "Pencarian stok" yang meluncur dari atas layar.
Future<void> showSearchStockModal(
  BuildContext context, {
  required List<PantryItem> items,
  required DateTime today,
  required ValueChanged<PantryItem> onEdit,
  ValueChanged<PantryItem>? onDiscard,
  ValueChanged<PantryItem>? onMovements,
  String initialQuery = '',
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup pencarian',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, _) {
      return Align(
        alignment: Alignment.topCenter,
        child: Material(
          color: AppColors.canvas,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            bottom: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 720,
                maxHeight: MediaQuery.of(dialogContext).size.height * 0.85,
              ),
              child: _SearchStockContent(
                items: items,
                today: today,
                initialQuery: initialQuery,
                onClose: () => Navigator.pop(dialogContext),
                onEdit: (item) {
                  Navigator.pop(dialogContext);
                  onEdit(item);
                },
                onDiscard: onDiscard == null
                    ? null
                    : (item) {
                        Navigator.pop(dialogContext);
                        onDiscard(item);
                      },
                onMovements: onMovements == null
                    ? null
                    : (item) {
                        Navigator.pop(dialogContext);
                        onMovements(item);
                      },
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final slide = Tween<Offset>(
        begin: const Offset(0, -1),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      return SlideTransition(position: slide, child: child);
    },
  );
}

class _SearchStockContent extends StatefulWidget {
  const _SearchStockContent({
    required this.items,
    required this.today,
    required this.initialQuery,
    required this.onClose,
    required this.onEdit,
    this.onDiscard,
    this.onMovements,
  });

  final List<PantryItem> items;
  final DateTime today;
  final String initialQuery;
  final VoidCallback onClose;
  final ValueChanged<PantryItem> onEdit;
  final ValueChanged<PantryItem>? onDiscard;
  final ValueChanged<PantryItem>? onMovements;

  @override
  State<_SearchStockContent> createState() => _SearchStockContentState();
}

class _SearchStockContentState extends State<_SearchStockContent> {
  static const _searchDelay = Duration(milliseconds: 300);

  late final _controller = TextEditingController(text: widget.initialQuery);
  final _debouncer = Debouncer(delay: _searchDelay);

  late String _query = widget.initialQuery.trim();
  String? _expandedId;

  @override
  void dispose() {
    _debouncer.dispose();
    _controller.dispose();
    super.dispose();
  }

  List<PantryItem> get _results {
    final q = _query.toLowerCase();
    if (q.isEmpty) return const [];
    return widget.items
        .where((it) => it.name.toLowerCase().contains(q))
        .toList();
  }

  StatusPillTone _toneFor(PantryItem it) =>
      switch (it.effectiveExpiryStatus(widget.today)) {
        'expired' => StatusPillTone.danger,
        'soon' => StatusPillTone.warn,
        'ok' => StatusPillTone.safe,
        _ => StatusPillTone.neutral,
      };

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final results = _results;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Kembali',
                onPressed: widget.onClose,
                icon: Icon(Icons.arrow_back, color: AppColors.ink),
              ),
              const SizedBox(width: 4),
              Text(
                'Pencarian stok',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _controller,
                  autofocus: true,
                  onChanged: (value) => _debouncer.run(() {
                    setState(() {
                      _query = value.trim();
                      _expandedId = null;
                    });
                  }),
                  decoration: InputDecoration(
                    hintText: 'Cari nama bahan…',
                    prefixIcon: Icon(Icons.search, color: AppColors.muted),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                if (query.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    '${results.length} hasil untuk "$query"',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (results.isEmpty)
                    Text(
                      'Tidak ada bahan yang cocok.',
                      style: TextStyle(fontSize: 14, color: AppColors.muted),
                    )
                  else
                    for (final it in results) ...[
                      PantryCard(
                        name: it.name,
                        quantity: it.shortQuantityLabel,
                        expiry: it.expiryLabel(widget.today),
                        expiryTone: _toneFor(it),
                        isExpired:
                            it.effectiveExpiryStatus(widget.today) == 'expired',
                        category: it.category,
                        location: it.location,
                        expiryDate:
                            it.expiryDateLabel ?? 'Tanggal belum diketahui',
                        expanded: _expandedId == it.id,
                        onToggle: () => setState(
                          () => _expandedId = _expandedId == it.id ? null : it.id,
                        ),
                        onEdit: () => widget.onEdit(it),
                        onDiscard: widget.onDiscard == null
                            ? null
                            : () => widget.onDiscard!(it),
                        onMovements: widget.onMovements == null
                            ? null
                            : () => widget.onMovements!(it),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
