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
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(Icons.circle, size: 7, color: _iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: _theme.textTheme.labelLarge?.copyWith(
              fontSize: 13,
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
    child: Padding(padding: const EdgeInsets.all(14), child: child),
  );

  Widget _options(
    List<(String, String, String, IconData)> options, {
    required String group,
    required Set<String> values,
    bool compact = false,
  }) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth < (compact ? 240 : 270)
          ? 1
          : (compact ? 3 : 2);
      final gap = compact ? 7.0 : 10.0;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (code, title, detail, icon) in options)
            SizedBox(
              width: width,
              child: _choice(
                title,
                detail,
                icon,
                selected: values.contains(code),
                compact: compact,
                onTap: widget.enabled
                    ? () => widget.onToggle(group, code)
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
    final foreground = selected ? Colors.white : _ink;
    final symbol = Icon(
      icon,
      size: compact ? 19 : 22,
      color: selected ? accent : _iconColor,
    );
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? brand : _mint,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: selected && _dark
              ? const BorderSide(color: accent)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(compact ? 8 : 12),
            child: Column(
              crossAxisAlignment: compact
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                if (compact)
                  symbol
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      symbol,
                      if (selected)
                        const Icon(
                          Icons.check_circle_outline,
                          size: 17,
                          color: accent,
                        ),
                    ],
                  ),
                SizedBox(height: compact ? 5 : 14),
                Text(
                  title,
                  textAlign: compact ? TextAlign.center : TextAlign.start,
                  style: _theme.textTheme.titleSmall?.copyWith(
                    fontSize: compact ? 12 : 14,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  textAlign: compact ? TextAlign.center : TextAlign.start,
                  style: _theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: foreground,
                  ),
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
        _options(
          meals,
          group: 'meal_types',
          values: widget.meals,
          compact: true,
        ),
        const SizedBox(height: 16),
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
                      'Takaran bahan mengikuti jumlah orang.',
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

  Widget _allergyChips() => Wrap(
    spacing: 7,
    runSpacing: 3,
    children: [
      for (final (code, label, icon) in allergens)
        FilterChip(
          avatar: Icon(
            icon,
            size: 16,
            color: widget.allergens.contains(code) ? accent : _iconColor,
          ),
          label: Text(label),
          labelStyle: _theme.textTheme.labelMedium?.copyWith(
            color: widget.allergens.contains(code) ? Colors.white : _ink,
          ),
          selected: widget.allergens.contains(code),
          backgroundColor: _mint,
          selectedColor: brand,
          checkmarkColor: accent,
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          onSelected: widget.enabled
              ? (_) => widget.onToggle('allergens', code)
              : null,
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
    final canAdd = widget.enabled && !full && widget.ingredients != null;
    return _surface(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.ingredients == null)
            const Text('Daftar bahan belum tersedia.')
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    enabled: canAdd,
                    onChanged: (_) => setState(() => _showResults = true),
                    onSubmitted: (_) => addOrShowResults(),
                    style: _theme.textTheme.bodySmall,
                    decoration: InputDecoration(
                      hintText: 'Cari bahan',
                      filled: true,
                      fillColor: _mint,
                      isDense: true,
                      prefixIcon: const Icon(Icons.search, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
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
          if (full)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Maksimal 10 bahan.'),
            ),
          if (_showResults && !full) ...[
            if (matches.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Bahan tidak ditemukan.'),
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
      _section('TARGET GIZI', badge: 'Fokus Menu'),
      _options(targets, group: 'targets', values: widget.targets),
      const SizedBox(height: 20),
      _section('JADWAL & PORSI', badge: 'Harian'),
      _schedule(),
      const SizedBox(height: 20),
      _section(
        'ALERGI & PANTANGAN',
        badge: '${widget.allergens.length} dipilih',
      ),
      _allergyChips(),
      const SizedBox(height: 20),
      _section('HINDARI BAHAN KHUSUS'),
      _ingredients(),
    ],
  );
}
