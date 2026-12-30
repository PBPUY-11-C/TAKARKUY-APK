import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';

import '../data/plan_models.dart';
import '../data/planner_repository.dart';

/// Saran dari server saat budget belum cukup (HTTP 400, `result` di body error).
typedef BudgetShortfall = ({int minimumBudget, int? feasibleDays, int? feasibleServings});

/// State form "Buat Rencana" satu halaman; aturan validasinya sama dengan PlannerForm di web.
class CreatePlanProvider extends ChangeNotifier {
  /// `preferences` adalah `profile['preferences']` dari AuthState, untuk isian awal.
  CreatePlanProvider(this._repo, {Map<String, dynamic>? preferences}) {
    if (preferences != null) _prefill(preferences);
  }

  static const mealChoices = [
    ('sarapan', 'Sarapan'),
    ('makan_siang', 'Makan Siang'),
    ('makan_malam', 'Makan Malam'),
  ];
  static const targetChoices = [
    ('seimbang', 'Seimbang'),
    ('tinggi_protein', 'Tinggi Protein'),
    ('rendah_kalori', 'Rendah Kalori'),
  ];
  static const riceChoices = [
    ('nasi', 'Nasi'),
    ('kentang', 'Kentang'),
    ('ubi', 'Ubi'),
    ('singkong', 'Singkong'),
    ('jagung', 'Jagung'),
    ('no', 'Tanpa Nasi'),
  ];
  static const maxBudget = 100000000;
  static const maxExclusions = 10;

  /// Batas `max_length` exclude_ingredients di PlannerForm, dihitung dari gabungan `', '`.
  static const maxExclusionText = 250;

  final PlannerRepository _repo;

  int budget = 150000;
  int days = 3;
  int servings = 2;
  final Set<String> mealTypes = {for (final (code, _) in mealChoices) code};
  final Set<String> targets = {'seimbang'};
  String rice = 'nasi';
  final List<String> exclusions = [];

  bool submitting = false;
  String? submitError;
  BudgetShortfall? shortfall;

  /// True setelah server menolak karena masih ada draft; form menunggu persetujuan mengganti.
  bool needsReplaceConfirmation = false;
  PlanSummary? _draft;
  bool _disposed = false;

  PlanInput get input => PlanInput(
        budget: budget,
        days: days,
        servings: servings,
        mealTypes: [for (final (code, _) in mealChoices) if (mealTypes.contains(code)) code],
        targets: [for (final (code, _) in targetChoices) if (targets.contains(code)) code],
        rice: rice,
        excludeIngredients: List.of(exclusions),
      );

  void _prefill(Map<String, dynamic> preferences) {
    Set<String> known(Object? raw, List<(String, String)> choices) => {
          if (raw is List)
            for (final (code, _) in choices)
              if (raw.contains(code)) code,
        };
    final meals = known(preferences['meal_types'], mealChoices);
    if (meals.isNotEmpty) mealTypes..clear()..addAll(meals);
    final goals = known(preferences['targets'], targetChoices);
    if (goals.isNotEmpty) targets..clear()..addAll(goals.contains('seimbang') ? {'seimbang'} : goals);
    final people = preferences['servings'];
    if (people is int && people >= 1 && people <= 10) servings = people;
    final avoided = preferences['avoided_ingredients'];
    if (avoided is List) {
      for (final item in avoided) {
        // Koma dibuang seperti planner_defaults di web, karena koma adalah pemisah bahan.
        final name = item is Map ? '${item['name'] ?? ''}'.replaceAll(',', '') : '';
        if (_exclusionError(name.trim()) == null) exclusions.add(name.trim());
      }
    }
  }

  void setBudget(int value) => _update(() => budget = value);

  void setDays(int value) => _update(() => days = value.clamp(1, 7));

  void changeServings(int delta) => _update(() => servings = (servings + delta).clamp(1, 10));

  void toggleMeal(String code) => _update(() => mealTypes.contains(code) ? mealTypes.remove(code) : mealTypes.add(code));

  /// "Seimbang" tidak bisa digabung target lain (PlannerForm.clean_targets): memilih salah satunya melepas yang lain.
  void toggleTarget(String code) => _update(() {
        if (targets.remove(code)) return;
        if (code == 'seimbang') {
          targets.clear();
        } else {
          targets.remove('seimbang');
        }
        targets.add(code);
      });

  void setRice(String code) => _update(() => rice = code);

  /// Menambah bahan yang dihindari; mengembalikan pesan error bila ditolak.
  String? addExclusion(String raw) {
    final error = _exclusionError(raw.trim());
    if (error == null) _update(() => exclusions.add(raw.trim()));
    return error;
  }

  String? _exclusionError(String name) {
    if (name.isEmpty) return 'Nama bahan wajib diisi.';
    if (name.contains(',')) return 'Satu bahan per isian, tanpa koma.';
    if (exclusions.length >= maxExclusions) return 'Maksimal $maxExclusions bahan.';
    if (exclusions.any((item) => item.toLowerCase() == name.toLowerCase())) return 'Bahan itu sudah ada.';
    if ([...exclusions, name].join(', ').length > maxExclusionText) {
      return 'Total bahan dihindari maksimal $maxExclusionText karakter.';
    }
    return null;
  }

  void removeExclusion(String name) => _update(() => exclusions.remove(name));

  String? _validate() {
    if (budget < 1) return 'Budget minimal Rp 1.';
    if (budget > maxBudget) return 'Budget maksimal Rp 100.000.000.';
    if (mealTypes.isEmpty) return 'Pilih minimal satu waktu makan.';
    if (targets.isEmpty) return 'Pilih minimal satu target gizi.';
    return null;
  }

  /// Menyusun rencana. `replaceDraft` dipakai setelah pengguna setuju draft lama diganti.
  Future<PlanDetail?> submit({bool replaceDraft = false}) async {
    if (submitting) return null; // ketuk ganda sebelum tombol sempat nonaktif
    submitError = _validate();
    shortfall = null;
    if (submitError != null) {
      _notify();
      return null;
    }
    submitting = true;
    _notify();
    try {
      PlanDetail plan;
      if (replaceDraft) {
        final draft = _draft ?? await _findDraft();
        plan = await _repo.create(input, replaceDraftId: draft?.id, replaceDraftVersion: draft?.version);
      } else {
        plan = await _repo.create(input);
      }
      needsReplaceConfirmation = false;
      _draft = null;
      return plan;
    } on ApiException catch (e) {
      // Server tidak mengirim kode khusus untuk 409; hanya draft yang benar-benar ada yang memicu dialog,
      // 409 lain (mis. konflik halal atau alergi) ditampilkan apa adanya.
      _draft = e.statusCode == 409 && !replaceDraft ? await _findDraft() : null;
      if (_draft != null) {
        needsReplaceConfirmation = true;
      } else {
        submitError = e.message;
        shortfall = _shortfall(e);
      }
      return null;
    } finally {
      submitting = false;
      _notify();
    }
  }

  Future<PlanSummary?> _findDraft() async {
    try {
      return (await _repo.list()).where((plan) => plan.isDraft).firstOrNull;
    } on ApiException {
      return null;
    }
  }

  static BudgetShortfall? _shortfall(ApiException e) {
    final result = e.statusCode == 400 ? (e.rawData?['result']) : null;
    if (result is! Map) return null;
    int? number(Object? value) => value == null ? null : num.tryParse('$value')?.round();
    final minimum = number(result['minimum_budget']);
    if (minimum == null) return null;
    return (
      minimumBudget: minimum,
      feasibleDays: number(result['feasible_days']),
      feasibleServings: number(result['feasible_servings']),
    );
  }

  void _update(void Function() change) {
    change();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Angka rupiah dari teks seperti "150.000"; teks kosong dianggap 0.
int parseRupiah(String text) => int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

/// Membuang selain angka dan menambahkan titik ribuan saat pengguna mengetik budget.
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '').replaceFirst(RegExp(r'^0+(?=\d)'), '');
    // Lebih panjang dari ini pasti di atas batas budget dan meluap dari int 64-bit.
    if (digits.length > 12) return oldValue;
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
      grouped.write(digits[i]);
    }
    final text = grouped.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
