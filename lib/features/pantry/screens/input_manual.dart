import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/takar_aurora_background.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/pantry_models.dart';
import '../data/pantry_repository.dart';

/// Layar "Input manual" (Tambah bahan tanpa struk).
/// Saat dibuka lewat Navigator dengan `returnPayloadOnly: true` (atau tanpa GoRouter/ApiClient),
/// mengembalikan Map item `{name, category, quantity, unit, location?, estimated_expires_on?}`;
/// saat dibuka langsung lewat GoRouter (`AppRoutes.pantryManual`), langsung mengirim ke
/// `POST /api/pantry/items/`.
class InputManualPage extends StatefulWidget {
  const InputManualPage({
    super.key,
    this.returnPayloadOnly = false,
    this.repository,
  });

  final bool returnPayloadOnly;
  final PantryRepository? repository;

  @override
  State<InputManualPage> createState() => _InputManualPageState();
}

class _InputManualPageState extends State<InputManualPage> {
  static const _months = [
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

  final _name = TextEditingController();
  final _quantity = TextEditingController();
  PantryOption _category = PantryOptions.categories.first;
  PantryOption _unit = PantryOptions.units.first;
  PantryOption _location = PantryOptions.locations.first;
  DateTime? _expiresOn;
  String? _nameError;
  String? _quantityError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  Future<void> _pickUnitSheet() async {
    if (_saving) return;
    final selected = await showModalBottomSheet<PantryOption>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: DraggableScrollableSheet(
          initialChildSize: 0.62,
          minChildSize: 0.4,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, controller) => Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Pilih Satuan',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: Icon(Icons.close_rounded, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: AppColors.border),
              Expanded(
                child: ListView.separated(
                  controller: controller,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  itemCount: PantryOptions.units.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (_, index) {
                    final option = PantryOptions.units[index];
                    final active = option.code == _unit.code;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      tileColor: active ? AppColors.soft : Colors.transparent,
                      title: Text(
                        option.label,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: active ? AppColors.green : AppColors.ink,
                        ),
                      ),
                      trailing: active
                          ? Icon(Icons.check_circle, color: AppColors.green)
                          : null,
                      onTap: () => Navigator.pop(sheetContext, option),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _unit = selected);
    }
  }

  Future<void> _pickExpiryDate() async {
    if (_saving) return;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiresOn ?? now.add(const Duration(days: 7)),
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(now.year + 10, now.month, now.day),
    );
    if (picked != null && mounted) {
      setState(() => _expiresOn = picked);
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    final name = PantryValidation.normalizeName(_name.text);
    final nameError = PantryValidation.validateName(
      _name.text,
      emptyMessage: 'Nama bahan wajib diisi.',
    );
    final quantityError = PantryValidation.validateQuantity(
      _quantity.text,
      allowZero: false,
    );
    final quantity = PantryValidation.parseQuantity(_quantity.text);

    setState(() {
      _nameError = nameError;
      _quantityError = quantityError;
    });
    if (nameError != null || quantityError != null || quantity == null) return;

    final itemPayload = <String, dynamic>{
      'name': name,
      'category': _category.code,
      'quantity': quantity,
      'unit': _unit.code,
      'location': _location.code,
      if (_expiresOn != null)
        'estimated_expires_on': pantryDate(_expiresOn!),
    };

    final api = context.read<ApiClient?>();
    final hasRouter = GoRouter.maybeOf(context) != null;
    final shouldSaveDirectly =
        !widget.returnPayloadOnly &&
        (widget.repository != null || (hasRouter && api != null));

    if (!shouldSaveDirectly) {
      Navigator.pop(context, itemPayload);
      return;
    }

    setState(() => _saving = true);
    try {
      final repo = widget.repository ?? PantryRepository(api!);
      await repo.create({
        'source': 'manual',
        'items': [itemPayload],
      });
      if (!mounted) return;
      showAppSnackBar(context, 'Bahan ditambahkan.', success: true);
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TakarAuroraBackground(
      child: Scaffold(
      appBar: AppBar(title: const Text('Isi Manual')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TakarCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                '* Wajib diisi - Tanpa struk',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.muted,
                                ),
                              ),
                              const SizedBox(height: 14),
                              _label('Nama bahan *'),
                              TextField(
                                controller: _name,
                                enabled: !_saving,
                                keyboardType: TextInputType.text,
                                inputFormatters: [
                                  LengthLimitingTextInputFormatter(
                                    PantryValidation.maxNameLength,
                                  ),
                                ],
                                onChanged: (_) {
                                  if (_nameError != null) {
                                    setState(() => _nameError = null);
                                  }
                                },
                                decoration: InputDecoration(
                                  hintText: 'Contoh: Tempe, Bayam, Telur',
                                  errorText: _nameError,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _label('Jumlah *'),
                                        TextField(
                                          controller: _quantity,
                                          enabled: !_saving,
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                          onChanged: (_) {
                                            if (_quantityError != null) {
                                              setState(
                                                () => _quantityError = null,
                                              );
                                            }
                                          },
                                          decoration: InputDecoration(
                                            hintText: 'Contoh: 250',
                                            errorText: _quantityError,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 5,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _label('Satuan *'),
                                        _UnitSelectorField(
                                          label: _unit.label,
                                          enabled: !_saving,
                                          onTap: _pickUnitSheet,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              _label('Kategori *'),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final option in PantryOptions.categories)
                                    ChoiceChip(
                                      label: Text(option.label),
                                      selected: _category.code == option.code,
                                      showCheckmark: false,
                                      selectedColor: AppColors.green,
                                      backgroundColor: Colors.transparent,
                                      side: BorderSide(
                                        color: _category.code == option.code
                                            ? AppColors.green
                                            : AppColors.border,
                                      ),
                                      labelStyle: TextStyle(
                                        fontSize: 13,
                                        fontWeight:
                                            _category.code == option.code
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: _category.code == option.code
                                            ? AppColors.surface
                                            : AppColors.ink,
                                      ),
                                      onSelected: _saving
                                          ? null
                                          : (_) => setState(
                                              () => _category = option,
                                            ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              _label('Lokasi simpan'),
                              Row(
                                children: [
                                  for (
                                    var i = 0;
                                    i < PantryOptions.locations.length;
                                    i++
                                  ) ...[
                                    if (i > 0) const SizedBox(width: 8),
                                    Expanded(
                                      child: _LocationSegmentCard(
                                        option: PantryOptions.locations[i],
                                        selected:
                                            _location.code ==
                                            PantryOptions.locations[i].code,
                                        enabled: !_saving,
                                        onTap: () => setState(
                                          () => _location =
                                              PantryOptions.locations[i],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 20),
                              _label('Perkiraan kedaluwarsa (opsional)'),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.canvas,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today_outlined,
                                      size: 18,
                                      color: AppColors.green,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _expiresOn == null
                                                ? 'Otomatis'
                                                : _formatDate(_expiresOn!),
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            _expiresOn == null
                                                ? 'Dihitung dari lokasi simpan'
                                                : 'Tanggal kedaluwarsa manual',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_expiresOn != null)
                                      IconButton(
                                        tooltip: 'Hapus tanggal',
                                        onPressed: _saving
                                            ? null
                                            : () => setState(
                                                () => _expiresOn = null,
                                              ),
                                        icon: Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                    TextButton(
                                      onPressed: _saving
                                          ? null
                                          : _pickExpiryDate,
                                      style: TextButton.styleFrom(
                                        backgroundColor: AppColors.surface,
                                        foregroundColor: AppColors.green,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        shape: StadiumBorder(
                                          side: BorderSide(
                                            color: AppColors.border,
                                          ),
                                        ),
                                        minimumSize: const Size(0, 36),
                                      ),
                                      child: const Text(
                                        'Edit',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Align(
                alignment: Alignment.center,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: _saving
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.surface,
                              ),
                            )
                          : const Text(
                              '+ Tambah ke Pantry',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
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
    ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    ),
  );
}

/// Tombol pemilih satuan berbentuk pill halus tanpa kotak PopupMenu atau tooltip "Show menu".
class _UnitSelectorField extends StatelessWidget {
  const _UnitSelectorField({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        side: BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.input),
        onTap: enabled ? onTap : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: AppColors.green,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu segmen lokasi simpan: Kulkas · Freezer · Suhu Ruang.
class _LocationSegmentCard extends StatelessWidget {
  const _LocationSegmentCard({
    required this.option,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final PantryOption option;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  IconData get _icon => switch (option.code) {
    'chiller' => Icons.kitchen_outlined,
    'freezer' => Icons.ac_unit_rounded,
    _ => Icons.wb_sunny_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: option.label,
      child: Material(
        color: selected ? AppColors.soft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? AppColors.green : AppColors.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _icon,
                  size: 22,
                  color: selected ? AppColors.green : AppColors.muted,
                ),
                const SizedBox(height: 6),
                Text(
                  option.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? AppColors.green : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
