import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_client.dart';

enum AccountSetting {
  account('Edit akun', 'profile/update'),
  preferences('Preferensi makanan', 'preferences/update'),
  password('Ganti kata sandi', 'password');

  const AccountSetting(this.title, this.endpoint);

  final String title;
  final String endpoint;
}

class AccountSettingsPage extends StatefulWidget {
  const AccountSettingsPage({
    super.key,
    required this.setting,
    required this.profile,
  });

  final AccountSetting setting;
  final Map<String, dynamic> profile;

  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  static const avatars = {
    'initials': 'Inisial',
    'takar': 'Si Takar',
    'chef': 'Koki',
    'rice': 'Nasi',
    'leaf': 'Daun',
    'tempe': 'Tempe',
    'carrot': 'Wortel',
  };
  static const targets = {
    'seimbang': 'Seimbang',
    'tinggi_protein': 'Tinggi protein',
    'rendah_kalori': 'Rendah kalori',
  };
  static const meals = {
    'sarapan': 'Pagi',
    'makan_siang': 'Siang',
    'makan_malam': 'Malam',
  };
  static const allergens = {
    'telur': 'Telur',
    'susu': 'Susu',
    'kacang_tanah': 'Kacang tanah',
    'kedelai': 'Kedelai',
    'gluten': 'Gluten / gandum',
    'ikan': 'Ikan',
    'krustasea': 'Udang / krustasea',
    'moluska': 'Kerang / cumi / moluska',
    'wijen': 'Wijen',
    'kacang_pohon': 'Kacang pohon',
    'sulfit': 'Sulfit',
  };

  final _form = GlobalKey<FormState>();
  late final Map<String, dynamic> _preferences;
  late final Map<String, dynamic> _values;
  bool _saving = false;
  bool _conflict = false;
  String? _error;
  String _search = '';
  final Map<String, String> _avoided = {};

  @override
  void initState() {
    super.initState();
    _preferences = widget.profile['preferences'] as Map<String, dynamic>? ?? {};
    _values = {...widget.profile};
    _values['avatar'] = avatars.containsKey(_values['avatar'])
        ? _values['avatar']
        : 'initials';
    for (final key in ['targets', 'meal_types', 'allergens']) {
      _values[key] = (_preferences[key] as List? ?? [])
          .whereType<String>()
          .toSet();
    }
    _values['servings'] = _preferences['servings']?.toString() ?? '1';
    for (final item in (_preferences['avoided_ingredients'] as List? ?? [])) {
      if (item is Map && item['code'] is String) {
        _avoided[item['code'] as String] =
            item['name']?.toString() ?? item['code'];
      }
    }
  }

  Future<void> _save() async {
    if (_saving || _conflict || !_form.currentState!.validate()) return;
    _form.currentState!.save();
    final body = switch (widget.setting) {
      AccountSetting.account => {
        for (final key in [
          'full_name',
          'username',
          'email',
          'avatar',
          'current_password',
          'version',
        ])
          key: _values[key],
      },
      AccountSetting.preferences => {
        for (final key in ['targets', 'meal_types', 'allergens'])
          key: (_values[key] as Set<String>).toList(),
        'servings': int.parse(_values['servings'] as String),
        'avoided_ingredients': _avoided.keys.toList(),
        'version': _values['version'],
      },
      AccountSetting.password => {
        for (final key in ['old_password', 'new_password1', 'new_password2'])
          key: _values[key],
      },
    };
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<ApiClient>().post(
        '/api/auth/${widget.setting.endpoint}/',
        body,
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _conflict = error.code == 'http_409';
        _error = error.message;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    String key,
    String label, {
    bool secret = false,
    bool optional = false,
  }) {
    return TextFormField(
      initialValue: secret ? null : _values[key]?.toString(),
      decoration: InputDecoration(labelText: label),
      obscureText: secret,
      keyboardType: key == 'servings'
          ? TextInputType.number
          : key == 'email'
          ? TextInputType.emailAddress
          : TextInputType.text,
      enabled: !_saving,
      validator: (value) {
        if (!optional && (value == null || value.trim().isEmpty)) {
          return 'Wajib diisi.';
        }
        if (key == 'servings') {
          final count = int.tryParse(value?.trim() ?? '');
          if (count == null || count < 1 || count > 10) {
            return 'Isi 1–10 porsi.';
          }
        }
        return null;
      },
      onSaved: (value) => _values[key] = secret ? value ?? '' : value?.trim(),
    );
  }

  List<Widget> _checks(String label, String key, Map<String, String> choices) {
    final selected = _values[key] as Set<String>;
    return [
      const SizedBox(height: 16),
      Text(label),
      for (final choice in choices.entries)
        CheckboxListTile(
          title: Text(choice.value),
          value: selected.contains(choice.key),
          onChanged: _saving
              ? null
              : (checked) => setState(() {
                  if (checked == true) {
                    if (key == 'targets') {
                      if (choice.key == 'seimbang') {
                        selected.clear();
                      } else {
                        selected.remove('seimbang');
                      }
                    }
                    selected.add(choice.key);
                  } else {
                    selected.remove(choice.key);
                  }
                }),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.setting.title)),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.setting == AccountSetting.account) ...[
                _field('full_name', 'Nama lengkap'),
                _field('username', 'Username'),
                _field('email', 'Email'),
                _field(
                  'current_password',
                  'Kata sandi saat ini jika mengganti email',
                  secret: true,
                  optional: true,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _values['avatar'] as String,
                  decoration: const InputDecoration(labelText: 'Avatar'),
                  items: [
                    for (final avatar in avatars.entries)
                      DropdownMenuItem(
                        value: avatar.key,
                        child: Text(avatar.value),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) => _values['avatar'] = value,
                ),
              ],
              if (widget.setting == AccountSetting.preferences) ...[
                _field('servings', 'Jumlah porsi'),
                ..._checks('Target makan', 'targets', targets),
                ..._checks('Waktu makan', 'meal_types', meals),
                ..._checks('Alergi', 'allergens', allergens),
                const SizedBox(height: 16),
                Text('Bahan yang dihindari (${_avoided.length}/10)'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final item in _avoided.entries)
                      InputChip(
                        label: Text(item.value),
                        onDeleted: _saving
                            ? null
                            : () => setState(() => _avoided.remove(item.key)),
                      ),
                  ],
                ),
                if (widget.profile['ingredient_choices'] is List) ...[
                  TextField(
                    decoration: const InputDecoration(labelText: 'Cari bahan'),
                    enabled: !_saving,
                    onChanged: (value) =>
                        setState(() => _search = value.trim().toLowerCase()),
                  ),
                  SizedBox(
                    height: 220,
                    child: Builder(
                      builder: (context) {
                        final choices =
                            (widget.profile['ingredient_choices'] as List)
                                .whereType<Map>()
                                .where(
                                  (item) => item['name']
                                      .toString()
                                      .toLowerCase()
                                      .contains(_search),
                                )
                                .toList();
                        if (choices.isEmpty) {
                          return const Center(
                            child: Text('Bahan tidak ditemukan.'),
                          );
                        }
                        return ListView(
                          children: [
                            for (final item in choices)
                              CheckboxListTile(
                                title: Text(item['name'].toString()),
                                value: _avoided.containsKey(
                                  item['ingredient_code'],
                                ),
                                onChanged:
                                    _saving ||
                                        (_avoided.length >= 10 &&
                                            !_avoided.containsKey(
                                              item['ingredient_code'],
                                            ))
                                    ? null
                                    : (checked) => setState(() {
                                        final code =
                                            item['ingredient_code'] as String;
                                        if (checked == true) {
                                          _avoided[code] = item['name']
                                              .toString();
                                        } else {
                                          _avoided.remove(code);
                                        }
                                      }),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ] else
                  const Text(
                    'Daftar bahan belum tersedia. Perbarui backend lalu muat ulang profil.',
                  ),
              ],
              if (widget.setting == AccountSetting.password) ...[
                _field('old_password', 'Kata sandi lama', secret: true),
                _field('new_password1', 'Kata sandi baru', secret: true),
                _field('new_password2', 'Ulangi kata sandi baru', secret: true),
              ],
              const SizedBox(height: 16),
              if (_error case final message?) Text(message),
              FilledButton(
                onPressed: _saving
                    ? null
                    : _conflict
                    ? () => Navigator.pop(context, false)
                    : _save,
                child: Text(
                  _saving
                      ? 'Menyimpan…'
                      : _conflict
                      ? 'Muat ulang profil'
                      : 'Simpan',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
