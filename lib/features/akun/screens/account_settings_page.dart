import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../password_requirements.dart';
import '../signup_validation.dart';
import 'food_preference_fields.dart';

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
    this.embedded = false,
    this.onSaved,
  });

  final bool embedded;
  final VoidCallback? onSaved;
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

  final _form = GlobalKey<FormState>();
  late final Map<String, dynamic> _values;
  bool _saving = false;
  bool _conflict = false;
  bool _passwordSubmitted = false;
  String? _error;
  final Map<String, String> _avoided = {};
  final Set<String> _visiblePasswords = {};

  bool get _changingPassword => widget.setting == AccountSetting.password;
  String get _newPassword => _values['new_password1'] as String? ?? '';

  @override
  void initState() {
    super.initState();
    final preferences =
        widget.profile['preferences'] as Map<String, dynamic>? ?? {};
    _values = {...widget.profile};
    _values['avatar'] = avatars.containsKey(_values['avatar'])
        ? _values['avatar']
        : 'initials';
    for (final key in ['targets', 'meal_types', 'allergens']) {
      _values[key] = (preferences[key] as List? ?? [])
          .whereType<String>()
          .toSet();
    }
    _values['servings'] =
        (int.tryParse(preferences['servings'].toString()) ?? 1).clamp(1, 10);
    for (final item in (preferences['avoided_ingredients'] as List? ?? [])) {
      if (item is Map && item['code'] is String) {
        _avoided[item['code'] as String] =
            item['name']?.toString() ?? item['code'];
      }
    }
  }

  Future<void> _save() async {
    if (_saving || _conflict) return;
    if (_changingPassword) setState(() => _passwordSubmitted = true);
    if (!_form.currentState!.validate()) return;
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
        'servings': _values['servings'],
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
      if (mounted) {
        if (_changingPassword) {
          _form.currentState!.reset();
          setState(() {
            _passwordSubmitted = false;
            _visiblePasswords.clear();
            _values.remove('old_password');
            _values.remove('new_password1');
            _values.remove('new_password2');
          });
        }
        if (widget.onSaved != null) {
          widget.onSaved!();
        } else {
          Navigator.pop(context, true);
        }
      }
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
    final canReveal = _changingPassword && secret;
    final visible = _visiblePasswords.contains(key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ),
          TextFormField(
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(fontSize: 12),
            initialValue: secret ? null : _values[key]?.toString(),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              floatingLabelBehavior: FloatingLabelBehavior.never,
              prefixIconConstraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 40,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              prefixIcon: Icon(
                secret
                    ? Icons.lock_outline
                    : key == 'email'
                    ? Icons.mail_outline
                    : key == 'username'
                    ? Icons.alternate_email
                    : Icons.person_outline,
                size: 18,
              ),
              suffixIcon: canReveal
                  ? IconButton(
                      tooltip: visible
                          ? 'Sembunyikan ${label.toLowerCase()}'
                          : 'Lihat ${label.toLowerCase()}',
                      icon: Icon(
                        visible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                      ),
                      onPressed: _saving
                          ? null
                          : () => setState(() {
                              if (!_visiblePasswords.remove(key)) {
                                _visiblePasswords.add(key);
                              }
                            }),
                    )
                  : null,
            ),
            obscureText: secret && !visible,
            autocorrect: !secret,
            enableSuggestions: !secret,
            keyboardType: secret
                ? TextInputType.visiblePassword
                : key == 'email'
                ? TextInputType.emailAddress
                : TextInputType.text,
            enabled: !_saving,
            autovalidateMode: canReveal && _passwordSubmitted
                ? AutovalidateMode.always
                : AutovalidateMode.disabled,
            validator: (value) {
              if (key == 'new_password1') {
                return SignupValidation.password(value);
              }
              if (key == 'new_password2') {
                return SignupValidation.confirmation(value, _newPassword);
              }
              final text = value ?? '';
              if (!optional && (secret ? text.isEmpty : text.trim().isEmpty)) {
                return 'Wajib diisi.';
              }
              return null;
            },
            onChanged: canReveal
                ? (value) => setState(() {
                    _values[key] = value;
                    _error = null;
                  })
                : null,
            onSaved: (value) =>
                _values[key] = secret ? value ?? '' : value?.trim(),
          ),
        ],
      ),
    );
  }

  void _togglePreference(String group, String value) {
    final selected = _values[group] as Set<String>;
    setState(() {
      if (selected.remove(value)) return;
      if (group == 'targets') {
        if (value == 'seimbang') {
          selected.clear();
        } else {
          selected.remove('seimbang');
        }
      }
      selected.add(value);
    });
  }

  Widget _avatarPicker() {
    const icons = {
      'takar': Icons.kitchen_outlined,
      'chef': Icons.soup_kitchen_outlined,
      'rice': Icons.rice_bowl_outlined,
      'leaf': Icons.eco_outlined,
      'tempe': Icons.grain,
      'carrot': Icons.restaurant,
    };
    final name = widget.profile['full_name']?.toString().trim() ?? '';
    final initial = name.isEmpty ? 'T' : name.substring(0, 1).toUpperCase();
    final selected = _values['avatar'] as String;
    return Column(
      children: [
        CircleAvatar(
          radius: 36,
          child: selected == 'initials'
              ? Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                )
              : Icon(icons[selected], size: 30),
        ),
        const SizedBox(height: 16),
        Text(
          avatars[selected]!,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const Text('Pilih karakter dapur favorit untuk profilmu'),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final item in avatars.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: selected == item.key,
                    avatar: Icon(icons[item.key] ?? Icons.person_outline),
                    label: Text(item.value),
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _values['avatar'] = item.key),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card(Widget child) => Card(
    margin: EdgeInsets.zero,
    color: Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF192D23)
        : Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final isPreferences = widget.setting == AccountSetting.preferences;
    final content = Form(
      key: _form,
      child: SingleChildScrollView(
        padding: widget.embedded && isPreferences
            ? EdgeInsets.zero
            : const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.setting == AccountSetting.account) ...[
              Text(
                'Data Pribadi',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'Kelola identitas akun masakmu',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontSize: 11),
              ),
              const SizedBox(height: 16),
              _field('full_name', 'Nama Lengkap *'),
              _field('username', 'Username Dapur *'),
              _field('email', 'Alamat Email *'),
              _field(
                'current_password',
                'Kata sandi saat ini jika mengganti email',
                secret: true,
                optional: true,
              ),
            ],
            if (isPreferences)
              FoodPreferenceFields(
                targets: _values['targets'] as Set<String>,
                meals: _values['meal_types'] as Set<String>,
                allergens: _values['allergens'] as Set<String>,
                servings: _values['servings'] as int,
                avoided: _avoided,
                ingredients: widget.profile['ingredient_choices'] as List?,
                enabled: !_saving && !_conflict,
                onToggle: _togglePreference,
                onServingsChanged: (count) =>
                    setState(() => _values['servings'] = count),
                onAdd: (code, name) => setState(() => _avoided[code] = name),
                onRemove: (code) => setState(() => _avoided.remove(code)),
              ),
            if (_changingPassword) ...[
              if (widget.embedded) ...[
                Text(
                  'Ganti kata sandi',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
              ],
              _field('old_password', 'Kata sandi lama', secret: true),
              _field('new_password1', 'Kata sandi baru', secret: true),
              _field(
                'new_password2',
                'Konfirmasi kata sandi baru',
                secret: true,
              ),
              PasswordRequirements(
                password: _newPassword,
                confirmation: _values['new_password2'] as String? ?? '',
              ),
            ],
            const SizedBox(height: 16),
            if (_error case final message?)
              Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              style: isPreferences
                  ? FilledButton.styleFrom(
                      backgroundColor: AppColors.lime,
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size.fromHeight(48),
                    )
                  : null,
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
                    : isPreferences
                    ? 'Simpan Preferensi Makanan'
                    : _changingPassword
                    ? 'Simpan Kata Sandi'
                    : widget.embedded &&
                          widget.setting == AccountSetting.account
                    ? 'Simpan Profil'
                    : 'Simpan',
              ),
            ),
          ],
        ),
      ),
    );
    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.setting == AccountSetting.account) ...[
            _card(
              Padding(
                padding: const EdgeInsets.all(18),
                child: _avatarPicker(),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (isPreferences) content else _card(content),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.setting.title)),
      body: content,
    );
  }
}
