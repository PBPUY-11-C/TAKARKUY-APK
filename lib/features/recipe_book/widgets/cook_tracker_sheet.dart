import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

import '../data/recipe_models.dart';
import '../data/recipe_repository.dart';
import '../providers/cook_tracker_provider.dart';

/// Membuka lembar formulir interaktif 3-langkah "Sudah Masak" dan mengembalikan
/// [CookResult] bila pengguna berhasil mengonfirmasi pencatatan masak.
Future<CookResult?> showCookTrackerSheet(
  BuildContext context, {
  required RecipeDetail detail,
}) {
  final api = context.read<ApiClient?>() ?? ApiClient();
  return showModalBottomSheet<CookResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => ChangeNotifierProvider(
      create: (_) => CookTrackerProvider(
        RecipeRepository(api),
        recipeCode: detail.recipeCode,
        recipeName: detail.name,
        initialServings: detail.servings,
        initialNote: detail.note?.content,
      ),
      child: CookTrackerSheet(initialNoteBeforeEdit: detail.note?.content),
    ),
  );
}

/// Formulir interaktif 3 langkah untuk fitur "Sudah Masak" (Cooking Tracker).
class CookTrackerSheet extends StatefulWidget {
  const CookTrackerSheet({super.key, this.initialNoteBeforeEdit});

  final String? initialNoteBeforeEdit;

  @override
  State<CookTrackerSheet> createState() => _CookTrackerSheetState();
}

class _CookTrackerSheetState extends State<CookTrackerSheet> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: widget.initialNoteBeforeEdit ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit(CookTrackerProvider provider) async {
    final ok = await provider.submitCook(
      initialNoteBeforeEdit: widget.initialNoteBeforeEdit,
    );
    if (!mounted || !ok || provider.result == null) return;
    Navigator.pop(context, provider.result);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CookTrackerProvider>();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Catat Sudah Masak',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                provider.recipeName,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              _StepIndicatorBar(activeStep: provider.step),
              if (provider.error != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    provider.error!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: switch (provider.step) {
                  0 => _StepOneSetup(
                    key: const ValueKey<int>(0),
                    provider: provider,
                  ),
                  1 => _StepTwoStockCheck(
                    key: const ValueKey<int>(1),
                    provider: provider,
                  ),
                  _ => _StepThreeConfirm(
                    key: const ValueKey<int>(2),
                    provider: provider,
                    noteController: _noteController,
                    onConfirm: () => _submit(provider),
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepIndicatorBar extends StatelessWidget {
  const _StepIndicatorBar({required this.activeStep});

  final int activeStep;

  static const _labels = ['1. Porsi', '2. Cek Stok', '3. Konfirmasi'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              decoration: BoxDecoration(
                color: i <= activeStep ? AppColors.green : AppColors.canvas,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: i <= activeStep ? AppColors.green : AppColors.border,
                ),
              ),
              child: Text(
                _labels[i],
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: i <= activeStep ? AppColors.surface : AppColors.muted,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StepOneSetup extends StatelessWidget {
  const _StepOneSetup({super.key, required this.provider});

  final CookTrackerProvider provider;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Jumlah porsi yang dimasak',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Kurangi porsi masak',
                onPressed: provider.servings > 1
                    ? () => provider.setServings(provider.servings - 1)
                    : null,
                icon: const Icon(Icons.remove_circle_outline_rounded),
              ),
              Text(
                '${provider.servings} porsi',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              IconButton(
                tooltip: 'Tambah porsi masak',
                onPressed: provider.servings < 10
                    ? () => provider.setServings(provider.servings + 1)
                    : null,
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            ],
          ),
        ),
        if (provider.validationErrors['servings'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              provider.validationErrors['servings']!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeThumbColor: AppColors.green,
          title: const Text(
            'Izinkan stok tanpa tanggal kedaluwarsa',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          subtitle: const Text(
            'Aktifkan bila bahan di Pantry belum memiliki perkiraan kedaluwarsa.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          value: provider.allowUnknownExpiry,
          onChanged: provider.setAllowUnknownExpiry,
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: provider.loadingPreview ? null : provider.runPreview,
            icon: provider.loadingPreview
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.surface,
                    ),
                  )
                : const Icon(Icons.search_rounded),
            label: Text(
              provider.loadingPreview
                  ? 'Memeriksa stok Pantry...'
                  : 'Periksa Pemakaian Stok',
            ),
          ),
        ),
      ],
    );
  }
}

class _StepTwoStockCheck extends StatelessWidget {
  const _StepTwoStockCheck({super.key, required this.provider});

  final CookTrackerProvider provider;

  @override
  Widget build(BuildContext context) {
    final preview = provider.preview!;
    final missing = preview.missing;
    final missingError = provider.validationErrors['missing'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (preview.batches.isNotEmpty) ...[
          const Text(
            'Stok Pantry yang Akan Dipotong',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
          const SizedBox(height: 6),
          for (final batch in preview.batches)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• ${batch.name}: ${formatGrams(batch.quantity)} ${batch.unit} (${formatGrams(batch.grams)} g)',
                style: const TextStyle(fontSize: 13, color: AppColors.ink),
              ),
            ),
          const SizedBox(height: 12),
        ],
        if (preview.manualBatches.isNotEmpty) ...[
          const Text(
            'Stok Tanpa Konversi Gram',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
          const SizedBox(height: 4),
          const Text(
            'Isi jumlah yang dipakai dan berat per satuannya agar stok ini ikut terpotong.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          for (final batch in preview.manualBatches)
            _ManualBatchInput(batch: batch, provider: provider),
          if (provider.validationErrors['manual'] != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                provider.validationErrors['manual']!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: provider.loadingPreview ? null : provider.runPreview,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Terapkan & periksa ulang'),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (missing.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  color: AppColors.green,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Semua bahan yang dilacak tersedia cukup di stok Pantry!',
                    style: TextStyle(
                      color: AppColors.green,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Bahan Kurang di Pantry (${missing.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.warn,
                ),
              ),
              TextButton(
                onPressed: provider.selectAllMissingAsExternal,
                child: const Text('Tandai semua dari luar Pantry'),
              ),
            ],
          ),
          const Text(
            'Centang bahan yang sudah kamu beli/pakai dari luar stok Pantry agar riwayat masak tetap tercatat akurat:',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 6),
          for (final item in missing)
            CheckboxListTile(
              value: provider.selectedExternalCodes.contains(
                item.ingredientCode,
              ),
              dense: true,
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.green,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                '${item.name ?? item.ingredientCode} (${formatGrams(item.grams)} g)',
                style: const TextStyle(fontSize: 13, color: AppColors.ink),
              ),
              onChanged: (_) =>
                  provider.toggleExternalIngredient(item.ingredientCode),
            ),
          if (missingError != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                missingError,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: provider.previousStep,
                child: const Text('Kembali'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: provider.proceedToConfirmation,
                child: const Text('Lanjut Konfirmasi'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Input jumlah & berat per satuan untuk batch Pantry yang belum punya konversi gram.
class _ManualBatchInput extends StatelessWidget {
  const _ManualBatchInput({required this.batch, required this.provider});

  final CookManualBatch batch;
  final CookTrackerProvider provider;

  @override
  Widget build(BuildContext context) {
    final id = batch.batchId;
    final error = provider.validationErrors['manual_$id'];
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            batch.name,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          Text(
            'Stok: ${formatGrams(batch.quantity)} ${batch.unit}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: provider.manualQuantities[id],
                  keyboardType: decimal,
                  decoration: InputDecoration(
                    labelText: 'Jumlah dipakai (${batch.unit})',
                  ),
                  onChanged: (value) => provider.setManualQuantity(id, value),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: provider.manualGramsPerUnit[id],
                  keyboardType: decimal,
                  decoration: InputDecoration(
                    labelText: 'Berat per ${batch.unit} (g)',
                  ),
                  onChanged: (value) =>
                      provider.setManualGramsPerUnit(id, value),
                ),
              ),
            ],
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                error,
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

class _StepThreeConfirm extends StatelessWidget {
  const _StepThreeConfirm({
    super.key,
    required this.provider,
    required this.noteController,
    required this.onConfirm,
  });

  final CookTrackerProvider provider;
  final TextEditingController noteController;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final preview = provider.preview!;
    final externalCount = provider.selectedExternalCodes.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.soft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ringkasan Pencatatan Masak',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.green,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '• Porsi dimasak: ${provider.servings} porsi\n'
                '• Stok Pantry dipotong: ${preview.batches.length} batch bahan\n'
                '• Bahan luar Pantry: $externalCount bahan',
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Catatan Hasil Masak (Opsional)',
          style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: noteController,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            hintText:
                'Tulis evaluasi rasa atau takaran untuk masak berikutnya...',
            errorText: provider.validationErrors['note'],
          ),
          onChanged: provider.setNoteDraft,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: provider.submitting ? null : provider.previousStep,
                child: const Text('Kembali'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: provider.submitting ? null : onConfirm,
                icon: provider.submitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.surface,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: Text(
                  provider.submitting ? 'Menyimpan...' : 'Konfirmasi Masak',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
