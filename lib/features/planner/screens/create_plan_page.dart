import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';

import '../data/planner_repository.dart';
import '../planner_format.dart';
import '../providers/create_plan_provider.dart';
import '../widgets/planner_pill.dart';

/// Form "Buat Rencana" satu halaman: anggaran, durasi, orang, waktu makan, target gizi, karbohidrat,
/// dan bahan dihindari. Ditutup dengan `Navigator.pop(context, planDetail)` setelah rencana dibuat.
class CreatePlanPage extends StatelessWidget {
  const CreatePlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
        final preferences = context.read<AuthState?>()?.profile?['preferences'];
        return CreatePlanProvider(
          PlannerRepository(context.read<ApiClient?>() ?? ApiClient()),
          preferences: preferences is Map ? Map<String, dynamic>.from(preferences) : null,
        );
      },
      child: const _CreatePlanView(),
    );
  }
}

class _CreatePlanView extends StatefulWidget {
  const _CreatePlanView();

  @override
  State<_CreatePlanView> createState() => _CreatePlanViewState();
}

class _CreatePlanViewState extends State<_CreatePlanView> {
  final _budget = TextEditingController(text: '150.000');
  final _exclusion = TextEditingController();
  String? _exclusionError;

  static const _quick = [('100rb', 100000), ('150rb', 150000), ('250rb', 250000)];

  @override
  void dispose() {
    _budget.dispose();
    _exclusion.dispose();
    super.dispose();
  }

  void _setBudget(CreatePlanProvider form, int value) {
    _budget.value = const RupiahInputFormatter().formatEditUpdate(_budget.value, TextEditingValue(text: '$value'));
    form.setBudget(value);
  }

  void _addExclusion(CreatePlanProvider form) {
    setState(() => _exclusionError = form.addExclusion(_exclusion.text));
    if (_exclusionError == null) _exclusion.clear();
  }

  Future<void> _submit(CreatePlanProvider form) async {
    var plan = await form.submit();
    if (!mounted) return;
    if (plan == null && form.needsReplaceConfirmation) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Ganti draft lama?'),
          content: const Text(
            'Masih ada draft yang belum disimpan. Draft itu akan diganti dengan rencana baru ini.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ganti draft')),
          ],
        ),
      );
      if (replace != true || !mounted) return;
      plan = await form.submit(replaceDraft: true);
      if (!mounted) return;
    }
    if (plan != null) Navigator.pop(context, plan);
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<CreatePlanProvider>();
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('Buat Rencana'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: TakarCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Total anggaran', style: _label),
              const SizedBox(height: 8),
              TextField(
                controller: _budget,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                onChanged: (text) => form.setBudget(parseRupiah(text)),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink),
                decoration: const InputDecoration(prefixText: 'Rp  ', hintText: '150.000'),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (label, value) in _quick)
                    PlannerPill(
                      label: label,
                      selected: form.budget == value,
                      lime: true,
                      onSelected: () => _setBudget(form, value),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text('≈ ${formatRupiah(form.input.perPersonPerDay)} / orang / hari',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.green)),
              const Text('Rp 1 sampai Rp 100.000.000, tanpa koma atau sen.', style: _hint),
              _gap,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Stepper(
                      label: 'Durasi',
                      value: form.days,
                      hint: '1 sampai 7 hari',
                      subject: 'hari',
                      onChange: form.changeDays,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Stepper(
                      label: 'Jumlah orang',
                      value: form.servings,
                      hint: '1 sampai 10 orang',
                      subject: 'orang',
                      onChange: form.changeServings,
                    ),
                  ),
                ],
              ),
              _gap,
              const Text('Waktu makan', style: _label),
              const SizedBox(height: 8),
              _Pills(
                choices: CreatePlanProvider.mealChoices,
                isSelected: form.mealTypes.contains,
                onSelected: form.toggleMeal,
              ),
              _gap,
              const Text('Target gizi', style: _label),
              const SizedBox(height: 8),
              _Pills(
                choices: CreatePlanProvider.targetChoices,
                isSelected: form.targets.contains,
                onSelected: form.toggleTarget,
              ),
              const SizedBox(height: 6),
              const Text('Seimbang tidak bisa digabung dengan target lain.', style: _hint),
              _gap,
              const Text('Karbohidrat', style: _label),
              const SizedBox(height: 8),
              _Pills(
                choices: CreatePlanProvider.riceChoices,
                isSelected: (code) => form.rice == code,
                onSelected: form.setRice,
              ),
              _gap,
              const Text('Hindari bahan khusus (opsional)', style: _label),
              const Text('Di luar alergi profil, khusus untuk rencana ini. Maksimal 10 bahan.', style: _hint),
              const SizedBox(height: 8),
              TextField(
                controller: _exclusion,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addExclusion(form),
                decoration: InputDecoration(
                  hintText: 'Tambah bahan...',
                  errorText: _exclusionError,
                  suffixIcon: IconButton(
                    tooltip: 'Tambah bahan',
                    onPressed: () => _addExclusion(form),
                    icon: const Icon(Icons.add),
                  ),
                ),
              ),
              if (form.exclusions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final name in form.exclusions)
                      InputChip(
                        label: Text(name),
                        onDeleted: () => form.removeExclusion(name),
                        deleteButtonTooltipMessage: 'Hapus $name',
                      ),
                  ],
                ),
              ],
              _gap,
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.shield_outlined, size: 20, color: AppColors.green),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text('Alergi dari profilmu otomatis aktif.',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.green)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (form.submitError != null) ...[
                _SubmitError(message: form.submitError!, shortfall: form.shortfall),
                const SizedBox(height: 10),
              ],
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: AppColors.surface,
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: form.submitting ? null : () => _submit(form),
                child: form.submitting
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.surface),
                      )
                    : const Text('Susun rencana', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _label = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink);
const _hint = TextStyle(fontSize: 12, color: AppColors.muted);
const _gap = SizedBox(height: 22);

class _Pills extends StatelessWidget {
  const _Pills({required this.choices, required this.isSelected, required this.onSelected});

  final List<(String, String)> choices;
  final bool Function(String code) isSelected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (code, label) in choices)
          PlannerPill(label: label, selected: isSelected(code), onSelected: () => onSelected(code)),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.hint,
    required this.subject,
    required this.onChange,
  });

  final String label;
  final int value;
  final String hint;
  final String subject;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _label),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.soft,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            children: [
              IconButton(tooltip: 'Kurangi $subject', onPressed: () => onChange(-1), icon: const Icon(Icons.remove)),
              Expanded(
                child: Text('$value',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
              ),
              IconButton(tooltip: 'Tambah $subject', onPressed: () => onChange(1), icon: const Icon(Icons.add)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(hint, style: _hint),
      ],
    );
  }
}

/// Pesan gagal dari server; saat budget kurang, ditambah saran yang sama dengan halaman Planner web.
class _SubmitError extends StatelessWidget {
  const _SubmitError({required this.message, required this.shortfall});

  final String message;
  final BudgetShortfall? shortfall;

  @override
  Widget build(BuildContext context) {
    const tip = TextStyle(fontSize: 13, color: AppColors.warn);
    final hint = shortfall;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.warnSoft, borderRadius: BorderRadius.circular(AppRadius.inset)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.warn),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: const TextStyle(fontSize: 14, color: AppColors.warn, fontWeight: FontWeight.w700)),
                if (hint != null) ...[
                  const SizedBox(height: 4),
                  Text('Naikkan budget ke ${formatRupiah(hint.minimumBudget)}', style: tip),
                  if (hint.feasibleDays != null) Text('Atau kurangi jadi ${hint.feasibleDays} hari', style: tip),
                  if (hint.feasibleServings != null) Text('Atau kurangi jadi ${hint.feasibleServings} orang', style: tip),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
