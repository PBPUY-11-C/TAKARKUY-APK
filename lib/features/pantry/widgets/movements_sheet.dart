import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/pantry_models.dart';

/// Bottom sheet Riwayat Pergerakan Stok (`GET /api/pantry/items/<id>/movements/`).
Future<void> showPantryMovementsSheet(
  BuildContext context, {
  required String itemName,
  required Future<List<PantryMovement>> Function() loadMovements,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: AppColors.canvas,
    constraints: const BoxConstraints(maxWidth: 720),
    builder: (_) => _PantryMovementsContent(
      itemName: itemName,
      loadMovements: loadMovements,
    ),
  );
}

class _PantryMovementsContent extends StatefulWidget {
  const _PantryMovementsContent({
    required this.itemName,
    required this.loadMovements,
  });

  final String itemName;
  final Future<List<PantryMovement>> Function() loadMovements;

  @override
  State<_PantryMovementsContent> createState() =>
      _PantryMovementsContentState();
}

class _PantryMovementsContentState extends State<_PantryMovementsContent> {
  List<PantryMovement> _rows = const [];
  bool _loading = true;
  String? _error;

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
      final data = await widget.loadMovements();
      if (!mounted) return;
      setState(() => _rows = data);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  StatusPillTone _toneFor(String kind) => switch (kind.toLowerCase()) {
    'masuk' => StatusPillTone.safe,
    'dibuang' => StatusPillTone.danger,
    'dipakai' => StatusPillTone.warn,
    _ => StatusPillTone.neutral,
  };

  String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    const months = [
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
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${months[local.month - 1]} ${local.year}, $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Riwayat Stok',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.itemName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.ink),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: AsyncStateView(
              loading: _loading,
              hasData: _rows.isNotEmpty,
              error: _error,
              onRetry: _load,
              empty: !_loading && _rows.isEmpty,
              emptyMessage: 'Belum ada riwayat perubahan untuk bahan ini.',
              builder: (_) => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _rows.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  final row = _rows[index];
                  return TakarCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        StatusPill(label: row.kind, tone: _toneFor(row.kind)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${row.before} → ${row.after}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatDate(row.createdAt),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
