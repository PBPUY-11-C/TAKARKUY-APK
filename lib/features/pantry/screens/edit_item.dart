import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/takar_aurora_background.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/pantry_models.dart';
import '../widgets/delete_modal.dart';

/// Form Edit bahan Pantry:
/// mendukung penuh 13 satuan valid Django & mempertahankan kategori lama/kosong bila tidak diubah.
class EditItemPage extends StatefulWidget {
  const EditItemPage({
    super.key,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.category,
    required this.location,
    this.expiresOn,
  });

  final String name;
  final double quantity;
  final String unit;
  final String category;
  final String location;
  final DateTime? expiresOn;

  @override
  State<EditItemPage> createState() => _EditItemPageState();
}

class _EditItemPageState extends State<EditItemPage> {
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

  late final _name = TextEditingController(text: widget.name);
  late final _quantity = TextEditingController(
    text: widget.quantity == widget.quantity.roundToDouble()
        ? widget.quantity.toStringAsFixed(0)
        : widget.quantity.toString().replaceFirst(RegExp(r'\.?0+$'), ''),
  );

  late final List<String> _unitOptions = _buildUnitOptions();
  late final List<String> _categoryOptions = _buildCategoryOptions();
  late final List<String> _locationOptions = _buildLocationOptions();

  late String _unit = _resolveInitialUnit();
  late String _category = _resolveInitialCategory();
  late String _location = _resolveInitialLocation();
  late DateTime? _expiresOn = widget.expiresOn;
  late bool _detailsOpen = widget.expiresOn != null;

  String? _nameError;
  String? _quantityError;

  String _resolveInitialUnit() {
    final mapped = PantryOptions.labelOf(PantryOptions.units, widget.unit);
    return mapped.trim().isEmpty ? PantryOptions.units.first.label : mapped;
  }

  String _resolveInitialCategory() {
    final trimmed = widget.category.trim();
    if (trimmed.isEmpty) return '';
    return PantryOptions.labelOf(PantryOptions.allCategories, trimmed);
  }

  String _resolveInitialLocation() {
    final trimmed = widget.location.trim();
    if (trimmed.isEmpty) return PantryOptions.locations.first.label;
    return PantryOptions.labelOf(PantryOptions.locations, trimmed);
  }

  List<String> _buildUnitOptions() {
    final list = [for (final u in PantryOptions.units) u.label];
    final initial = _resolveInitialUnit();
    if (!list.contains(initial)) list.insert(0, initial);
    return list;
  }

  List<String> _buildCategoryOptions() {
    final list = [for (final c in PantryOptions.categories) c.label];
    final initial = _resolveInitialCategory();
    if (initial.isNotEmpty && !list.contains(initial)) {
      list.insert(0, initial);
    }
    return list;
  }

  List<String> _buildLocationOptions() {
    final list = [for (final l in PantryOptions.locations) l.label];
    final initial = _resolveInitialLocation();
    if (!list.contains(initial)) list.insert(0, initial);
    return list;
  }

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    super.dispose();
  }

  String _dateLabel(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiresOn ?? now,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(now.year + 10, now.month, now.day),
    );
    if (picked != null) setState(() => _expiresOn = picked);
  }

  void _save() {
    final name = PantryValidation.normalizeName(_name.text);
    final nameError = PantryValidation.validateName(_name.text);
    final quantityError = PantryValidation.validateQuantity(
      _quantity.text,
      allowZero: true,
    );
    final quantity = PantryValidation.parseQuantity(_quantity.text);

    setState(() {
      _nameError = nameError;
      _quantityError = quantityError;
    });
    if (nameError != null || quantityError != null || quantity == null) return;

    Navigator.pop(context, {
      'action': 'save',
      'name': name,
      'quantity': quantity,
      'unit': _unit,
      'category': _category,
      'location': _location,
      'expiresOn': _expiresOn,
    });
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDeleteItemSheet(
      context,
      itemName: widget.name,
    );
    if (confirmed == true && mounted) {
      Navigator.pop(context, {'action': 'delete'});
    }
  }

  @override
  Widget build(BuildContext context) {
    return TakarAuroraBackground(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Edit Bahan')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _formCard(),
                        const SizedBox(height: 14),
                        _deleteCard(),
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
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Batal',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _save,
                          child: const Text(
                            'Simpan',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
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

  Widget _formCard() {
    return TakarCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label('Nama bahan *'),
          TextField(
            controller: _name,
            keyboardType: TextInputType.text,
            inputFormatters: [
              LengthLimitingTextInputFormatter(PantryValidation.maxNameLength),
            ],
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
            decoration: InputDecoration(
              hintText: 'Contoh: Daging Ayam',
              errorText: _nameError,
            ),
          ),
          const SizedBox(height: 14),
          _label('Jumlah *'),
          TextField(
            controller: _quantity,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (_quantityError != null) setState(() => _quantityError = null);
            },
            decoration: InputDecoration(
              hintText: 'Contoh: 500 atau 1.5',
              errorText: _quantityError,
            ),
          ),
          const SizedBox(height: 14),
          _label('Satuan *'),
          _dropdownField(
            value: _unit,
            options: _unitOptions,
            onSelected: (v) => setState(() => _unit = v),
          ),
          const SizedBox(height: 14),
          _label('Kategori'),
          _dropdownField(
            value: _category.isEmpty ? 'Tidak dipilih' : _category,
            options: _categoryOptions,
            onSelected: (v) => setState(() => _category = v),
          ),
          const SizedBox(height: 14),
          _label('Lokasi simpan'),
          _dropdownField(
            value: _location,
            options: _locationOptions,
            onSelected: (v) => setState(() => _location = v),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _detailsOpen = !_detailsOpen),
              icon: Icon(
                _detailsOpen
                    ? Icons.keyboard_arrow_up
                    : Icons.calendar_today_outlined,
                size: 18,
              ),
              label: const Text('Tanggal & detail tambahan (opsional)'),
            ),
          ),
          if (_detailsOpen) ...[
            const SizedBox(height: 6),
            _label('Tanggal kedaluwarsa'),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(AppRadius.input),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.input),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.event_outlined,
                      size: 18,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _expiresOn == null
                            ? 'Pilih tanggal'
                            : _dateLabel(_expiresOn!),
                        style: TextStyle(
                          fontSize: 14,
                          color: _expiresOn == null
                              ? AppColors.muted
                              : AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_expiresOn != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() => _expiresOn = null),
                  child: Text(
                    'Hapus Tanggal',
                    style: TextStyle(color: AppColors.danger),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _deleteCard() {
    return TakarCard(
      borderColor: AppColors.danger.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Hapus Bahan',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Bahan akan dihapus dari stok setelah kamu konfirmasi.',
            style: TextStyle(fontSize: 14, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _confirmDelete,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: BorderSide(color: AppColors.danger.withValues(alpha: 0.45)),
            ),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text(
              'Hapus',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ],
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

  Widget _dropdownField({
    required String value,
    required List<String> options,
    required ValueChanged<String> onSelected,
  }) {
    return PopupMenuButton<String>(
      initialValue: options.contains(value) ? value : null,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final o in options)
          PopupMenuItem(
            value: o,
            child: Text(
              o,
              style: TextStyle(fontSize: 14, color: AppColors.ink),
            ),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.soft,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.green,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down,
              size: 20,
              color: AppColors.green,
            ),
          ],
        ),
      ),
    );
  }
}
