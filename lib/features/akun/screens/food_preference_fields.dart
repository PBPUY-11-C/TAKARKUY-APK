import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

/// Pilihan preferensi, sama dengan `PlannerForm`/`ALLERGEN_CHOICES` di Django.
const targetLabels = {
  'seimbang': 'Seimbang',
  'tinggi_protein': 'Tinggi Protein',
  'rendah_kalori': 'Rendah Kalori',
};
const mealLabels = {
  'sarapan': 'Sarapan',
  'makan_siang': 'Siang',
  'makan_malam': 'Malam',
};
const allergenLabels = {
  'telur': 'Telur',
  'susu': 'Susu',
  'kacang_tanah': 'Kacang tanah',
  'kedelai': 'Kedelai',
  'gluten': 'Gluten / gandum',
  'ikan': 'Ikan',
  'krustasea': 'Udang / krustasea',
  'moluska': 'Kerang / moluska',
  'wijen': 'Wijen',
  'kacang_pohon': 'Kacang pohon',
  'sulfit': 'Sulfit',
};

/// Label pilihan yang dipilih, berurutan sesuai daftar [labels].
List<String> selectedLabels(Map<String, String> labels, Iterable selected) => [
  for (final entry in labels.entries)
    if (selected.contains(entry.key)) entry.value,
];

/// "A", "A & B", "A, B & C".
String joinNames(List<String> names) => names.length < 2
    ? names.join()
    : '${names.take(names.length - 1).join(', ')} & ${names.last}';

/// Ringkasan satu baris untuk menu Pengaturan, mis. "Seimbang · 2 Orang · 2 Alergi".
String preferenceSubtitle(Map? preferences) {
  final targets = selectedLabels(
    targetLabels,
    preferences?['targets'] as List? ?? const [],
  );
  final allergens = (preferences?['allergens'] as List? ?? const []).length;
  return '${targets.isEmpty ? 'Belum diatur' : joinNames(targets)} · '
      '${preferences?['servings'] ?? 1} Orang · $allergens Alergi';
}

/// Isian preferensi makanan: pratinjau langsung, kartu pilihan, alergi, dan bahan dihindari.
class FoodPreferenceFields extends StatefulWidget {
  const FoodPreferenceFields({
    super.key,
    required this.targets,
    required this.meals,
    required this.allergens,
    required this.servings,
    required this.avoided,
    required this.ingredients,
    required this.enabled,
    required this.errors,
    required this.onToggle,
    required this.onServingsChanged,
    required this.onAdd,
    required this.onRemove,
  });

  final Set<String> targets;
  final Set<String> meals;
  final Set<String> allergens;
  final int servings;
  final Map<String, String> avoided;

  /// `profile['ingredient_choices']`: `[{ingredient_code, name}]`.
  final List? ingredients;
  final bool enabled;

  /// Pesan error per field server (`targets`, `meal_types`, `servings`, ...).
  final Map<String, String> errors;
  final void Function(String group, String value) onToggle;
  final ValueChanged<int> onServingsChanged;
  final void Function(String code, String name) onAdd;
  final ValueChanged<String> onRemove;

  @override
  State<FoodPreferenceFields> createState() => _FoodPreferenceFieldsState();
}

class _FoodPreferenceFieldsState extends State<FoodPreferenceFields> {
  static const _targetIcons = {
    'seimbang': Icons.balance,
    'tinggi_protein': Icons.fitness_center,
    'rendah_kalori': Icons.local_fire_department_outlined,
  };
  static const limit = 10;
  final _search = TextEditingController();
  bool _showResults = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _preview {
    final targets = selectedLabels(targetLabels, widget.targets);
    final meals = selectedLabels(mealLabels, widget.meals);
    final avoid = [
      ...selectedLabels(allergenLabels, widget.allergens),
      ...widget.avoided.values,
    ];
    return [
      if (targets.isNotEmpty) 'Menu ${joinNames(targets)}',
      '${widget.servings} Orang',
      if (meals.isNotEmpty) meals.join(', '),
      avoid.isEmpty ? 'Tanpa pantangan' : 'Bebas ${joinNames(avoid)}',
      'Halal',
    ].join(' · ');
  }

  Widget _section(
    String key,
    String title,
    Widget child, {
    List<String> errorKeys = const [],
  }) {
    final errors = [
      for (final name in [key, ...errorKeys]) ?widget.errors[name],
    ];
    return Padding(
      key: ValueKey('section-$key'),
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ),
          TakarCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                child,
                for (final message in errors)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewCard() => TakarCard(
    borderColor: AppColors.soft,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.green,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: const Text(
            'PRATINJAU REKOMENDASI',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Semantics(
          liveRegion: true,
          child: Text(
            _preview,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );

  /// Kartu segmen horizontal untuk target gizi.
  Widget _targetCards() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final MapEntry(key: code, value: label) in targetLabels.entries) ...[
        if (code != targetLabels.keys.first) const SizedBox(width: 8),
        Expanded(child: _targetCard(code, label)),
      ],
    ],
  );

  Widget _targetCard(String code, String label) {
    final selected = widget.targets.contains(code);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.soft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.inset),
          side: BorderSide(
            color: selected ? AppColors.green : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.enabled ? () => widget.onToggle('targets', code) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_targetIcons[code], size: 22, color: AppColors.green),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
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

  Widget _pill(
    String label, {
    required bool selected,
    required VoidCallback onTap,
    bool warn = false,
  }) {
    final (fill, accent) = warn
        ? (AppColors.warnSoft, AppColors.warn)
        : (AppColors.soft, AppColors.green);
    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: selected,
      checkmarkColor: accent,
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? accent : AppColors.ink,
      ),
      backgroundColor: AppColors.surface,
      selectedColor: fill,
      side: BorderSide(color: selected ? accent : AppColors.border),
      shape: const StadiumBorder(),
      onSelected: widget.enabled ? (_) => onTap() : null,
    );
  }

  Widget _mealsAndServings() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final MapEntry(key: code, value: label) in mealLabels.entries)
            _pill(
              label,
              selected: widget.meals.contains(code),
              onTap: () => widget.onToggle('meal_types', code),
            ),
        ],
      ),
      const Divider(height: 24, color: AppColors.border),
      Row(
        children: [
          const Expanded(
            child: Text(
              'Porsi per makan',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Kurangi porsi',
            icon: const Icon(Icons.remove_circle_outline),
            color: AppColors.green,
            onPressed: widget.enabled && widget.servings > 1
                ? () => widget.onServingsChanged(widget.servings - 1)
                : null,
          ),
          Text(
            '${widget.servings} Orang',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          IconButton(
            tooltip: 'Tambah porsi',
            icon: const Icon(Icons.add_circle_outline),
            color: AppColors.green,
            onPressed: widget.enabled && widget.servings < 10
                ? () => widget.onServingsChanged(widget.servings + 1)
                : null,
          ),
        ],
      ),
    ],
  );

  Widget _allergens() => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final MapEntry(key: code, value: label) in allergenLabels.entries)
        _pill(
          label,
          warn: true,
          selected: widget.allergens.contains(code),
          onTap: () => widget.onToggle('allergens', code),
        ),
    ],
  );

  Widget _ingredients() {
    final query = _search.text.trim().toLowerCase();
    final matches = <String, String>{
      for (final item in (widget.ingredients ?? const []).whereType<Map>())
        if (item['ingredient_code'] case final String code)
          if (item['name'] case final String name)
            if (!widget.avoided.containsKey(code) &&
                name.toLowerCase().contains(query))
              code: name,
    };

    void add(MapEntry<String, String> item) {
      widget.onAdd(item.key, item.value);
      _search.clear();
      setState(() => _showResults = false);
    }

    void addOrShowResults() {
      final exact = matches.entries.where(
        (item) => item.value.toLowerCase() == query,
      );
      if (exact.length == 1) {
        add(exact.single);
      } else if (query.isNotEmpty && matches.length == 1) {
        add(matches.entries.single);
      } else {
        setState(() => _showResults = true);
      }
    }

    final full = widget.avoided.length >= limit;
    final hasCatalog = widget.ingredients?.isNotEmpty ?? false;
    final canAdd = widget.enabled && !full && hasCatalog;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasCatalog)
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('avoided-search'),
                  controller: _search,
                  enabled: canAdd,
                  onChanged: (_) => setState(() => _showResults = true),
                  onSubmitted: (_) => addOrShowResults(),
                  style: const TextStyle(color: AppColors.ink, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Cari bahan, mis. jeroan',
                    hintStyle: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 14,
                    ),
                    isDense: true,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: canAdd ? addOrShowResults : null,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah'),
              ),
            ],
          )
        else
          const Row(
            children: [
              Icon(Icons.info_outline, color: AppColors.muted, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Katalog bahan belum tersedia.',
                  style: TextStyle(color: AppColors.ink, fontSize: 14),
                ),
              ),
            ],
          ),
        if (full)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Maksimal 10 bahan.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
        if (_showResults && canAdd) ...[
          if (matches.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Bahan ini tidak ada di katalog. Coba nama lain.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ),
          for (final item in matches.entries.take(5))
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              minTileHeight: 48,
              title: Text(item.value, style: const TextStyle(fontSize: 14)),
              trailing: const Icon(Icons.add, size: 20, color: AppColors.green),
              onTap: () => add(item),
            ),
          if (matches.length > 5)
            const Text(
              'Ketik nama bahan untuk mempersempit hasil.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
        ],
        if (widget.avoided.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final item in widget.avoided.entries)
                InputChip(
                  label: Text(
                    item.value,
                    style: const TextStyle(
                      color: AppColors.warn,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  deleteButtonTooltipMessage: 'Hapus bahan',
                  deleteIconColor: AppColors.warn,
                  backgroundColor: AppColors.warnSoft,
                  side: const BorderSide(color: AppColors.warn),
                  shape: const StadiumBorder(),
                  onDeleted: widget.enabled
                      ? () => widget.onRemove(item.key)
                      : null,
                ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _previewCard(),
      _section('targets', 'TARGET GIZI', _targetCards()),
      _section(
        'meal_types',
        'WAKTU MAKAN & PORSI',
        _mealsAndServings(),
        errorKeys: const ['servings'],
      ),
      _section('allergens', 'ALERGI', _allergens()),
      _section('avoided_ingredients', 'BAHAN DIHINDARI', _ingredients()),
    ],
  );
}
