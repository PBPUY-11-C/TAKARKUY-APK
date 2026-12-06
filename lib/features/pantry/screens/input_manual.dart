import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/pantry_models.dart';
import '../data/pantry_repository.dart';

/// Layar "Input manual" (Tambah bahan tanpa struk).
/// Saat dibuka lewat Navigator dengan `returnPayloadOnly: true` (atau tanpa GoRouter/ApiClient),
/// mengembalikan Map `{name, category, quantity, unit}`; saat dibuka langsung lewat GoRouter
/// (`AppRoutes.pantryManual`), langsung mengirim ke `POST /api/pantry/items/`.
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
  final _name = TextEditingController();
  final _quantity = TextEditingController();
  PantryOption _category = PantryOptions.categories.first;
  PantryOption _unit = PantryOptions.units.first;
  String? _nameError;
  String? _quantityError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final name = PantryValidation.normalizeName(_name.text);
    final nameError = PantryValidation.validateName(
      _name.text,
      emptyMessage: 'Nama bahan makanan wajib diisi.',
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
      showAppSnackBar(context, 'Bahan ditambahkan');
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
    return Scaffold(
      appBar: AppBar(title: const Text('Input manual')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TakarCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          '* Wajib diisi · Tanpa struk',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _label('Nama Bahan Makanan *'),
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
                        const SizedBox(height: 16),
                        _label('Kategori *'),
                        _dropdown<PantryOption>(
                          value: _category.label,
                          options: PantryOptions.categories,
                          labelOf: (o) => o.label,
                          onSelected: (o) => setState(() => _category = o),
                        ),
                        const SizedBox(height: 16),
                        _label('Jumlah *'),
                        TextField(
                          controller: _quantity,
                          enabled: !_saving,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) {
                            if (_quantityError != null) {
                              setState(() => _quantityError = null);
                            }
                          },
                          decoration: InputDecoration(
                            hintText: 'Contoh: 250 atau 1.5',
                            errorText: _quantityError,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _label('Satuan *'),
                        _dropdown<PantryOption>(
                          value: _unit.label,
                          options: PantryOptions.units,
                          labelOf: (o) => o.label,
                          onSelected: (o) => setState(() => _unit = o),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    ),
  );

  Widget _dropdown<T>({
    required String value,
    required List<T> options,
    required String Function(T) labelOf,
    required ValueChanged<T> onSelected,
  }) {
    return PopupMenuButton<int>(
      enabled: !_saving,
      onSelected: (index) => onSelected(options[index]),
      itemBuilder: (_) => [
        for (var i = 0; i < options.length; i++)
          PopupMenuItem(
            value: i,
            child: Text(
              labelOf(options[i]),
              style: const TextStyle(fontSize: 14, color: AppColors.ink),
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
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.green,
                ),
              ),
            ),
            const Icon(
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
