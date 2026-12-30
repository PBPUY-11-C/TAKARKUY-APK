import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/core/widgets/takar_aurora_background.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';

import '../data/planner_repository.dart';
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
    // Bahan yang sudah diketik tetapi belum ditekan "+" ikut dihindari, bukan diabaikan diam-diam.
    if (_exclusion.text.trim().isNotEmpty) {
      _addExclusion(form);
      if (_exclusionError != null) return;
    }
    var plan = await form.submit();
    if (!mounted) return;
    if (plan == null && form.needsReplaceConfirmation) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Ganti draft lama?'),
          content: const Text(
            'Kamu masih punya draft yang belum disimpan. Draft itu bakal diganti dengan rencana baru ini.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ganti Draft')),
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
    return TakarAuroraBackground(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        titleSpacing: 8,
        title: const Text('Buat Rencana'),
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: Semantics(
              label: 'Kembali',
              button: true,
              child: Tooltip(
                message: 'Kembali',
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.pop(context),
                    child: Center(
                      child: Material(
                        color: AppColors.surface,
                        shape: CircleBorder(
                          side: BorderSide(color: AppColors.border),
                        ),
                        elevation: 1,
                        shadowColor: Colors.black.withValues(alpha: 0.08),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.arrow_back,
                            size: 20,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: TakarCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('Total Budget', style: _label),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '≈ ${formatRupiah(form.input.perPersonPerDay)} / orang / hari',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.green,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _budget,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                onChanged: (text) => form.setBudget(parseRupiah(text)),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
                decoration: InputDecoration(
                  prefixText: 'Rp ',
                  prefixStyle: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                  hintText: '150.000',
                  filled: true,
                  fillColor: AppColors.soft,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: AppColors.green, width: 1.5),
                  ),
                ),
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
                      onSelected: () => _setBudget(form, value),
                    ),
                ],
              ),
              _gap,
              Text('Durasi', style: _label),
              const SizedBox(height: 10),
              _DaySelector(days: form.days, onSelect: form.setDays),
              _gap,
              Row(
                children: [
                  Expanded(child: Text('Jumlah orang', style: _label)),
                  const SizedBox(width: 8),
                  _CompactPeopleStepper(
                    value: form.servings,
                    onChange: form.changeServings,
                  ),
                ],
              ),
              _gap,
              Text('Waktu makan', style: _label),
              const SizedBox(height: 8),
              _SingleRowPills(
                choices: CreatePlanProvider.mealChoices,
                isSelected: form.mealTypes.contains,
                onSelected: form.toggleMeal,
              ),
              _gap,
              Text('Target gizi', style: _label),
              const SizedBox(height: 8),
              _SingleRowPills(
                choices: CreatePlanProvider.targetChoices,
                isSelected: form.targets.contains,
                onSelected: form.toggleTarget,
              ),
              const SizedBox(height: 6),
              Text('"Seimbang" nggak bisa digabung dengan target lain.', style: _hint),
              _gap,
              Text('Karbohidrat', style: _label),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (code, label) in CreatePlanProvider.riceChoices)
                    PlannerPill(
                      label: label,
                      selected: form.rice == code,
                      onSelected: () => form.setRice(code),
                    ),
                ],
              ),
              _gap,
              Text('Bahan yang dihindari (opsional)', style: _label),
              Text('Di luar alergi profil, khusus untuk rencana ini. Maksimal 10 bahan.', style: _hint),
              const SizedBox(height: 8),
              TextField(
                controller: _exclusion,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addExclusion(form),
                decoration: InputDecoration(
                  hintText: 'Tambah bahan…',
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
                child: Row(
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
                  foregroundColor: AppColors.onGreen,
                  minimumSize: const Size.fromHeight(54),
                ),
                onPressed: form.submitting ? null : () => _submit(form),
                child: form.submitting
                    ? SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.onGreen,
                        ),
                      )
                    : const Text(
                        'Susun Rencana',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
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

// Getter, bukan final: warnanya harus ikut berganti saat mode gelap dinyalakan.
TextStyle get _label => TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink);
TextStyle get _hint => TextStyle(fontSize: 12, color: AppColors.muted);
const _gap = SizedBox(height: 22);

class _SingleRowPills extends StatelessWidget {
  const _SingleRowPills({
    required this.choices,
    required this.isSelected,
    required this.onSelected,
  });

  final List<(String, String)> choices;
  final bool Function(String code) isSelected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < choices.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: ChoiceChip(
              label: SizedBox(
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(choices[i].$2),
                ),
              ),
              selected: isSelected(choices[i].$1),
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              labelPadding: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              selectedColor: AppColors.green,
              backgroundColor: AppColors.surface,
              side: BorderSide(
                color: isSelected(choices[i].$1)
                    ? Colors.transparent
                    : AppColors.border,
              ),
              shape: const StadiumBorder(),
              labelStyle: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isSelected(choices[i].$1)
                    ? AppColors.onGreen
                    : AppColors.ink,
              ),
              onSelected: (_) => onSelected(choices[i].$1),
            ),
          ),
        ],
      ],
    );
  }
}

class _DaySelector extends StatelessWidget {
  const _DaySelector({required this.days, required this.onSelect});

  final int days;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var d = 1; d <= 7; d++) ...[
          if (d > 1) const SizedBox(width: 5),
          Expanded(
            flex: d == days ? 2 : 1,
            child: Material(
              color: d == days ? AppColors.green : AppColors.surface,
              shape: StadiumBorder(
                side: BorderSide(
                  color: d == days ? Colors.transparent : AppColors.border,
                ),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onSelect(d),
                child: SizedBox(
                  height: 36,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          d == days ? '$d hari' : '$d',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: d == days ? AppColors.onGreen : AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CompactPeopleStepper extends StatelessWidget {
  const _CompactPeopleStepper({required this.value, required this.onChange});

  final int value;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperCircleButton(
            tooltip: 'Kurangi orang',
            icon: Icons.remove,
            onTap: () => onChange(-1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              '$value orang',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          _StepperCircleButton(
            tooltip: 'Tambah orang',
            icon: Icons.add,
            onTap: () => onChange(1),
          ),
        ],
      ),
    );
  }
}

class _StepperCircleButton extends StatelessWidget {
  const _StepperCircleButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 48,
        height: 48,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Center(
            child: Material(
              color: AppColors.surface,
              shape: CircleBorder(side: BorderSide(color: AppColors.border)),
              child: SizedBox(
                width: 30,
                height: 30,
                child: Icon(icon, size: 16, color: AppColors.ink),
              ),
            ),
          ),
        ),
      ),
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
    final tip = TextStyle(fontSize: 13, color: AppColors.warn);
    final hint = shortfall;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.warnSoft, borderRadius: BorderRadius.circular(AppRadius.inset)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppColors.warn),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: TextStyle(fontSize: 14, color: AppColors.warn, fontWeight: FontWeight.w700)),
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
