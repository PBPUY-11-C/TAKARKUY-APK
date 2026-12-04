import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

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
  final List? ingredients;
  final bool enabled;
  final void Function(String group, String value) onToggle;
  final ValueChanged<int> onServingsChanged;
  final void Function(String code, String name) onAdd;
  final ValueChanged<String> onRemove;

  @override
  State<FoodPreferenceFields> createState() => _FoodPreferenceFieldsState();
}

class _FoodPreferenceFieldsState extends State<FoodPreferenceFields> {
  static const targets = [
    ('seimbang', 'Seimbang', 'Menu beragam sehari-hari', Icons.balance),
    (
      'tinggi_protein',
      'Tinggi Protein',
      'Utamakan protein',
      Icons.fitness_center,
    ),
    (
      'rendah_kalori',
      'Rendah Kalori',
      'Pilihan menu lebih ringan',
      Icons.local_fire_department_outlined,
    ),
  ];
  static const meals = [
    ('sarapan', 'Pagi', '06.00–09.00', Icons.wb_sunny_outlined),
    ('makan_siang', 'Siang', '11.30–13.30', Icons.wb_twilight),
    ('makan_malam', 'Malam', '18.00–20.00', Icons.nightlight_outlined),
  ];
  static const allergens = [
    ('telur', 'Telur', Icons.egg_outlined),
    ('susu', 'Susu', Icons.local_cafe_outlined),
    ('kacang_tanah', 'Kacang tanah', Icons.scatter_plot_outlined),
    ('kedelai', 'Kedelai', Icons.grain),
    ('gluten', 'Gluten / gandum', Icons.bakery_dining_outlined),
    ('ikan', 'Ikan', Icons.set_meal_outlined),
    ('krustasea', 'Udang / krustasea', Icons.restaurant_outlined),
    ('moluska', 'Kerang / moluska', Icons.restaurant_outlined),
    ('wijen', 'Wijen', Icons.grain),
    ('kacang_pohon', 'Kacang pohon', Icons.scatter_plot_outlined),
    ('sulfit', 'Sulfit', Icons.science_outlined),
  ];

  static const accent = AppColors.lime;
  static const brand = Color(0xFF00583F);
  static const limit = 10;
  final _search = TextEditingController();
  bool _showResults = false;
  bool _showAllAllergens = false;

  ThemeData get _theme => Theme.of(context);
  bool get _dark => _theme.brightness == Brightness.dark;
  Color get _mint => _dark ? const Color(0xFF243A30) : const Color(0xFFD6EDE2);
  Color get _ink => _theme.colorScheme.onSurface;
  Color get _iconColor => _dark ? _theme.colorScheme.primary : brand;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _section(String title, {String? badge}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: _theme.textTheme.labelLarge?.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (badge != null)
          DecoratedBox(
            decoration: BoxDecoration(
              color: _mint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              child: Text(badge, style: _theme.textTheme.labelSmall),
            ),
          ),
      ],
    ),
  );

  Widget _surface(Widget child) => Card(
    margin: EdgeInsets.zero,
    elevation: 0,
    color: _dark ? const Color(0xFF192D23) : Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );

  Widget _targetCards() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (code, title, detail, icon) in targets)
        Padding(
          padding: EdgeInsets.only(top: code == targets.first.$1 ? 0 : 8),
          child: _choice(
            title,
            detail,
            icon,
            selected: widget.targets.contains(code),
            compact: false,
            onTap: widget.enabled
                ? () => widget.onToggle('targets', code)
                : null,
          ),
        ),
    ],
  );

  Widget _mealCards() => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 8.0;
      final width = constraints.maxWidth < 240
          ? constraints.maxWidth
          : (constraints.maxWidth - gap * 2) / 3;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (code, title, detail, icon) in meals)
            SizedBox(
              width: width,
              child: _choice(
                title,
                detail,
                icon,
                selected: widget.meals.contains(code),
                compact: true,
                onTap: widget.enabled
                    ? () => widget.onToggle('meal_types', code)
                    : null,
              ),
            ),
        ],
      );
    },
  );

  Widget _choice(
    String title,
    String detail,
    IconData icon, {
    required bool selected,
    required bool compact,
    required VoidCallback? onTap,
  }) {
    final strongSelection = selected && !compact;
    final foreground = strongSelection ? Colors.white : _ink;
    final symbol = Icon(
      icon,
      size: compact ? 19 : 22,
      color: strongSelection ? accent : _iconColor,
    );
    final labels = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          title,
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: _theme.textTheme.titleSmall?.copyWith(
            fontSize: compact ? 12 : 14,
            fontWeight: FontWeight.w600,
            color: foreground,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          detail,
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: _theme.textTheme.bodySmall?.copyWith(
            fontSize: 11,
            color: strongSelection
                ? Colors.white
                : _theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: strongSelection
            ? brand
            : compact && !selected
            ? _theme.colorScheme.surface
            : _mint,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: compact
              ? BorderSide(
                  color: selected
                      ? _iconColor
                      : _theme.colorScheme.outlineVariant,
                )
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 6 : 14,
              vertical: 12,
            ),
            child: compact
                ? Column(children: [symbol, const SizedBox(height: 6), labels])
                : Row(
                    children: [
                      symbol,
                      const SizedBox(width: 12),
                      Expanded(child: labels),
                      if (selected)
                        const Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: accent,
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _schedule() => _surface(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Waktu Makan', style: _theme.textTheme.titleSmall),
        const SizedBox(height: 9),
        _mealCards(),
        const SizedBox(height: 16),
        Divider(height: 1, color: _theme.colorScheme.outlineVariant),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 138,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Porsi Masak', style: _theme.textTheme.titleSmall),
                    Text(
                      'Jumlah orang per makan.',
                      style: _theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Kurangi porsi',
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: widget.enabled && widget.servings > 1
                          ? () => widget.onServingsChanged(widget.servings - 1)
                          : null,
                    ),
                    Column(
                      children: [
                        Text(
                          widget.servings.toString(),
                          style: _theme.textTheme.titleMedium?.copyWith(
                            color: _iconColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text('Orang', style: _theme.textTheme.labelSmall),
                      ],
                    ),
                    IconButton(
                      tooltip: 'Tambah porsi',
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: widget.enabled && widget.servings < 10
                          ? () => widget.onServingsChanged(widget.servings + 1)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _allergyChips() {
    final extra = allergens.skip(6);
    final hidden = extra.where((item) => !widget.allergens.contains(item.$1));
    final visible = _showAllAllergens
        ? allergens
        : [
            ...allergens.take(6),
            ...extra.where((item) => widget.allergens.contains(item.$1)),
          ];
    return _surface(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (code, label, icon) in visible)
                _allergyChip(code, label, icon),
            ],
          ),
          if (_showAllAllergens || hidden.isNotEmpty)
            TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () =>
                  setState(() => _showAllAllergens = !_showAllAllergens),
              icon: Icon(
                _showAllAllergens ? Icons.expand_less : Icons.expand_more,
                size: 18,
              ),
              label: Text(
                _showAllAllergens ? 'Ringkas daftar' : 'Lihat semua alergi',
              ),
            ),
        ],
      ),
    );
  }

  Widget _allergyChip(String code, String label, IconData icon) {
    final selected = widget.allergens.contains(code);
    return FilterChip(
      avatar: Icon(
        selected ? Icons.check : icon,
        size: 16,
        color: selected ? accent : _iconColor,
      ),
      showCheckmark: false,
      label: Text(label),
      labelStyle: _theme.textTheme.labelMedium?.copyWith(
        color: selected ? Colors.white : _ink,
      ),
      selected: selected,
      backgroundColor: _mint,
      selectedColor: brand,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: widget.enabled
          ? (_) => widget.onToggle('allergens', code)
          : null,
    );
  }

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
    return _surface(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasCatalog)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: _mint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      enabled: canAdd,
                      onChanged: (_) => setState(() => _showResults = true),
                      onSubmitted: (_) => addOrShowResults(),
                      style: _theme.textTheme.bodySmall,
                      decoration: InputDecoration(
                        hintText: 'Cari nama bahan',
                        filled: false,
                        isDense: true,
                        prefixIcon: const Icon(Icons.search, size: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      backgroundColor: brand,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: canAdd ? addOrShowResults : null,
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Tambah'),
                  ),
                ],
              ),
            ),
          if (!hasCatalog)
            Row(
              children: [
                Icon(Icons.info_outline, color: _iconColor, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Katalog bahan belum tersedia.',
                    style: _theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          if (full)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Maksimal 10 bahan.'),
            ),
          if (_showResults && !full && hasCatalog) ...[
            if (matches.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Bahan ini tidak ada di katalog. Coba nama lain.'),
              ),
            for (final item in matches.entries.take(5))
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(item.value),
                trailing: const Icon(Icons.add, size: 18),
                onTap: canAdd ? () => add(item) : null,
              ),
            if (matches.length > 5)
              Text(
                'Ketik nama bahan untuk mempersempit hasil.',
                style: _theme.textTheme.bodySmall,
              ),
          ],
          if (widget.avoided.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 7,
              children: [
                for (final item in widget.avoided.entries)
                  InputChip(
                    label: Text(
                      item.value,
                      style: _theme.textTheme.labelMedium,
                    ),
                    deleteButtonTooltipMessage: 'Hapus bahan',
                    backgroundColor: _mint,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    onDeleted: widget.enabled
                        ? () => widget.onRemove(item.key)
                        : null,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Preferensi Makanan',
        style: _theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: 22,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Sesuaikan saran porsi dan resep dengan preferensimu.',
        style: _theme.textTheme.bodyMedium,
      ),
      const SizedBox(height: 20),
      _section('Target Gizi'),
      _targetCards(),
      const SizedBox(height: 20),
      _section('Jadwal & Porsi'),
      _schedule(),
      const SizedBox(height: 20),
      _section(
        'Alergi & Pantangan',
        badge: '${widget.allergens.length} dipilih',
      ),
      _allergyChips(),
      const SizedBox(height: 20),
      _section('Hindari Bahan Khusus'),
      _ingredients(),
    ],
  );
}
