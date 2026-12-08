import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

import '../data/my_recipe.dart';

/// Membuka form tambah resep (atau ubah resep bila [recipe] diisi).
/// [onSubmit] mengirim ke server dan melempar ApiException bila ditolak; hasilnya true bila tersimpan.
Future<bool> showRecipeFormSheet(
  BuildContext context, {
  MyRecipe? recipe,
  required Future<void> Function(MyRecipeInput input) onSubmit,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
      useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 720),
    builder: (_) => RecipeForm(recipe: recipe, onSubmit: onSubmit),
  );
  return saved == true;
}

/// Isi form resep: nama, waktu makan, porsi, harga, bahan, dan cara memasak (satu per baris).
class RecipeForm extends StatefulWidget {
  const RecipeForm({super.key, this.recipe, required this.onSubmit});

  final MyRecipe? recipe;
  final Future<void> Function(MyRecipeInput input) onSubmit;

  @override
  State<RecipeForm> createState() => _RecipeFormState();
}

class _RecipeFormState extends State<RecipeForm> {
  /// Kolom yang punya tempat pesan error sendiri; error kolom lain tampil sebagai banner.
  static const _fieldKeys = {'nama', 'porsi', 'bahan', 'langkah', 'estimasi_harga'};

  final _formKey = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.recipe?.nama);
  late final _porsi = TextEditingController(text: '${widget.recipe?.porsi ?? 1}');
  late final _harga = TextEditingController(text: widget.recipe?.estimasiHarga?.toString());
  late final _bahan = TextEditingController(text: widget.recipe?.bahan);
  late final _langkah = TextEditingController(text: widget.recipe?.langkah);
  late String _waktu = myRecipeMealTimes.containsKey(widget.recipe?.waktuMakan)
      ? widget.recipe!.waktuMakan
      : 'siang';

  bool _saving = false;
  String? _formError;
  Map<String, String> _serverErrors = {};

  @override
  void dispose() {
    _nama.dispose();
    _porsi.dispose();
    _harga.dispose();
    _bahan.dispose();
    _langkah.dispose();
    super.dispose();
  }

  String? _validateNama(String? value) {
    if (_serverErrors['nama'] != null) return _serverErrors['nama'];
    return (value ?? '').trim().isEmpty ? 'Nama resep wajib diisi.' : null;
  }

  String? _validatePorsi(String? value) {
    if (_serverErrors['porsi'] != null) return _serverErrors['porsi'];
    final porsi = int.tryParse((value ?? '').trim());
    return porsi == null || porsi < 1 || porsi > 10 ? 'Porsi harus 1–10.' : null;
  }

  String? _validateHarga(String? value) {
    if (_serverErrors['estimasi_harga'] != null) return _serverErrors['estimasi_harga'];
    return (value ?? '').trim().length > 9 ? 'Harga melebihi batas.' : null;
  }

  String? _validateBahan(String? value) {
    if (_serverErrors['bahan'] != null) return _serverErrors['bahan'];
    return (value ?? '').trim().isEmpty ? 'Tulis minimal satu bahan.' : null;
  }

  String? _validateLangkah(String? value) {
    if (_serverErrors['langkah'] != null) return _serverErrors['langkah'];
    return (value ?? '').trim().isEmpty ? 'Tulis minimal satu langkah.' : null;
  }

  /// Pesan pertama dari error per kolom Django: `[{"message": "...", "code": "..."}]`.
  String? _firstMessage(Object? value) {
    if (value is! List || value.isEmpty) return null;
    final first = value.first;
    if (first is Map && first['message'] is String) return first['message'] as String;
    return first is String ? first : null;
  }

  void _showServerError(ApiException error) {
    final errors = <String, String>{};
    error.fields?.forEach((key, value) {
      final message = _firstMessage(value);
      if (message != null) errors[key] = message;
    });
    setState(() {
      _saving = false;
      _serverErrors = errors;
      _formError = errors.keys.any(_fieldKeys.contains) ? null : error.message;
    });
    _formKey.currentState?.validate();
  }

  Future<void> _submit() async {
    if (_saving) return;
    _serverErrors = {};
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _formError = null;
    });
    final harga = _harga.text.trim();
    final input = MyRecipeInput(
      nama: _nama.text.trim(),
      waktuMakan: _waktu,
      porsi: int.parse(_porsi.text.trim()),
      bahan: _bahan.text.trim(),
      langkah: _langkah.text.trim(),
      estimasiHarga: harga.isEmpty ? null : int.tryParse(harga),
    );
    try {
      await widget.onSubmit(input);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) _showServerError(error);
    }
  }

  /// Kolom berdampingan di layar lebar, bertumpuk di layar sempit.
  Widget _group(bool wide, List<Widget> children) {
    if (!wide) {
      return Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            children[i],
          ],
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: children[i]),
        ],
      ],
    );
  }

  void _clearServerError(String field) {
    if (_serverErrors.containsKey(field)) {
      setState(() => _serverErrors.remove(field));
    }
  }

  Widget _multiline({
    required String fieldKey,
    required TextEditingController controller,
    required String label,
    required String hint,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_saving,
      minLines: 5,
      maxLines: 8,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: (_) => _clearServerError(fieldKey),
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintMaxLines: 3,
        alignLabelWithHint: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.recipe != null;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _formKey,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 560;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          editing ? 'Edit Resep' : 'Tambah Resep',
                          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        onPressed: _saving ? null : () => Navigator.of(context).pop(false),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Simpan resep andalanmu. Tulis satu bahan atau langkah per baris.',
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _nama,
                    enabled: !_saving,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [LengthLimitingTextInputFormatter(100)],
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    onChanged: (_) => _clearServerError('nama'),
                    validator: _validateNama,
                    decoration: const InputDecoration(
                      labelText: 'Nama resep',
                      hintText: 'Contoh: Sayur sop ibu',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _group(wide, [
                    DropdownButtonFormField<String>(
                      initialValue: _waktu,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Waktu makan'),
                      items: [
                        for (final entry in myRecipeMealTimes.entries)
                          DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) {
                              if (value != null) setState(() => _waktu = value);
                            },
                    ),
                    TextFormField(
                      controller: _porsi,
                      enabled: !_saving,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(2),
                      ],
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      onChanged: (_) => _clearServerError('porsi'),
                      validator: _validatePorsi,
                      decoration: const InputDecoration(labelText: 'Porsi'),
                    ),
                    TextFormField(
                      controller: _harga,
                      enabled: !_saving,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      onChanged: (_) => _clearServerError('estimasi_harga'),
                      validator: _validateHarga,
                      decoration: const InputDecoration(
                        labelText: 'Harga (Rp)',
                        helperText: 'Opsional',
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  _group(wide, [
                    _multiline(
                      fieldKey: 'bahan',
                      controller: _bahan,
                      label: 'Bahan',
                      hint: '200 g ayam\n2 buah wortel\n3 siung bawang putih',
                      validator: _validateBahan,
                    ),
                    _multiline(
                      fieldKey: 'langkah',
                      controller: _langkah,
                      label: 'Cara Memasak',
                      hint: 'Rebus ayam hingga matang\nMasukkan wortel',
                      validator: _validateLangkah,
                    ),
                  ]),
                  if (_formError != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(_formError!, style: TextStyle(color: AppColors.danger)),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _saving ? null : () => Navigator.of(context).pop(false),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: _saving ? null : _submit,
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2.5),
                              )
                            : Text(editing ? 'Simpan Perubahan' : 'Simpan Resep'),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}