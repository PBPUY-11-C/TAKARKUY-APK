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
  String? _emailDraft;
  final Map<String, String> _avoided = {};
  final Set<String> _visiblePasswords = {};

  bool get _changingPassword => widget.setting == AccountSetting.password;
  String get _newPassword => _values['new_password1'] as String? ?? '';
  bool get _editingAccount => widget.setting == AccountSetting.account;
  bool get _emailChanged {
    final savedEmail = widget.profile['email']?.toString() ?? '';
    return (_emailDraft ?? savedEmail).trim().toLowerCase() != savedEmail;
  }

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
          'version',
        ])
          key: _values[key],
        if (_emailChanged) 'current_password': _values['current_password'],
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
    IconData? icon,
    String? hint,
    double bottomSpacing = 16,
  }) {
    final visible = _visiblePasswords.contains(key);
    final theme = Theme.of(context);
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextFormField(
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 14),
            initialValue: secret ? null : _values[key]?.toString(),
            decoration: InputDecoration(
              hintText: hint,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
              floatingLabelBehavior: FloatingLabelBehavior.never,
              prefixIconConstraints: const BoxConstraints(
                minWidth: 44,
                minHeight: 48,
              ),
              prefixIconColor: theme.colorScheme.onSurfaceVariant,
              border: fieldBorder,
              enabledBorder: fieldBorder,
              focusedBorder: fieldBorder.copyWith(
                borderSide: BorderSide(color: theme.colorScheme.primary),
              ),
              prefixIcon: Icon(
                icon ??
                    (secret
                        ? Icons.lock_outline
                        : key == 'email'
                        ? Icons.mail_outline
                        : key == 'username'
                        ? Icons.alternate_email
                        : Icons.person_outline),
                size: 18,
              ),
              suffixIcon: secret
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
            autovalidateMode: _changingPassword && _passwordSubmitted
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
              if (secret ? text.isEmpty : text.trim().isEmpty) {
                return 'Wajib diisi.';
              }
              return null;
            },
            onChanged: _changingPassword
                ? (value) => setState(() {
                    _values[key] = value;
                    _error = null;
                  })
                : key == 'email'
                ? (value) => setState(() {
                    _emailDraft = value;
                    _error = null;
                    if (!_emailChanged) {
                      _visiblePasswords.remove('current_password');
                    }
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
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final mint = dark ? const Color(0xFF243A30) : const Color(0xFFDDF5E9);
    const green = Color(0xFF00583F);
    final username = widget.profile['username']?.toString().trim() ?? '';
    final name = widget.profile['full_name']?.toString().trim() ?? '';
    final displayName = name.isNotEmpty
        ? name
        : username.isNotEmpty
        ? username
        : 'Profil';
    final selected = _values['avatar'] as String;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeading('Avatar Profil', Icons.face_outlined),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: mint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 27,
                backgroundColor: green,
                foregroundColor: Colors.white,
                child: selected == 'initials'
                    ? Text(
                        displayName.characters.first.toUpperCase(),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : Icon(icons[selected], size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (username.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '@$username',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final item in avatars.entries)
              ChoiceChip(
                selected: selected == item.key,
                showCheckmark: false,
                avatar: Icon(
                  selected == item.key
                      ? Icons.check
                      : icons[item.key] ?? Icons.person_outline,
                  size: 16,
                  color: selected == item.key
                      ? AppColors.lime
                      : theme.colorScheme.primary,
                ),
                label: Text(item.value),
                labelStyle: theme.textTheme.labelMedium?.copyWith(
                  color: selected == item.key
                      ? Colors.white
                      : theme.colorScheme.onSurface,
                ),
                backgroundColor: mint,
                selectedColor: green,
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onSelected: _saving || _conflict
                    ? null
                    : (_) => setState(() => _values['avatar'] = item.key),
              ),
          ],
        ),
      ],
    );
  }

  Widget _sectionHeading(String title, IconData icon) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, color: theme.colorScheme.primary, size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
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

  Widget _securityBanner() {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? const Color(0xFF243A30)
            : const Color(0xFFDDF5E9),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.lime,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.shield_outlined,
              size: 20,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sesi akun aktif',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Siapkan sandi lama untuk memperbarui sandi.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPreferences = widget.setting == AccountSetting.preferences;
    final confirmation = _values['new_password2'] as String? ?? '';
    final saveLabel = _saving
        ? 'Menyimpan…'
        : _conflict
        ? 'Muat ulang profil'
        : isPreferences
        ? 'Simpan Preferensi Makanan'
        : _changingPassword
        ? 'Perbarui Sandi'
        : widget.embedded && widget.setting == AccountSetting.account
        ? 'Simpan Profil'
        : 'Simpan';
    final content = Form(
      key: _form,
      child: SingleChildScrollView(
        padding: widget.embedded && isPreferences
            ? EdgeInsets.zero
            : const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_editingAccount) ...[
              _sectionHeading('Data Pribadi', Icons.badge_outlined),
              const SizedBox(height: 20),
              _field('full_name', 'Nama Lengkap *'),
              _field('username', 'Username Dapur *'),
              _field(
                'email',
                'Alamat Email *',
                bottomSpacing: _emailChanged ? 16 : 0,
              ),
              if (_emailChanged)
                _field(
                  'current_password',
                  'Verifikasi perubahan email',
                  secret: true,
                  hint: 'Masukkan kata sandi saat ini',
                  bottomSpacing: 0,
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
                _sectionHeading('Ubah Kata Sandi', Icons.lock_reset),
                const SizedBox(height: 20),
              ],
              _field(
                'old_password',
                'Kata sandi lama',
                secret: true,
                icon: Icons.lock_outline,
                hint: 'Masukkan kata sandi lama',
              ),
              _field(
                'new_password1',
                'Kata sandi baru',
                secret: true,
                icon: Icons.key_outlined,
                hint: 'Minimal 8 karakter',
                bottomSpacing: 8,
              ),
              PasswordRequirements(password: _newPassword, asChips: true),
              const SizedBox(height: 16),
              _field(
                'new_password2',
                'Konfirmasi kata sandi baru',
                secret: true,
                icon: Icons.verified_user_outlined,
                hint: 'Ulangi kata sandi baru',
                bottomSpacing: 0,
              ),
              if (confirmation.isNotEmpty) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: PasswordRequirement(
                    label: 'Cocok',
                    satisfied:
                        SignupValidation.confirmation(
                          confirmation,
                          _newPassword,
                        ) ==
                        null,
                    asChip: true,
                  ),
                ),
              ],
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
                      textStyle: const TextStyle(fontWeight: FontWeight.w600),
                    )
                  : FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      textStyle: const TextStyle(fontWeight: FontWeight.w600),
                    ),
              onPressed: _saving
                  ? null
                  : _conflict
                  ? () => Navigator.pop(context, false)
                  : _save,
              child: !_saving && !_conflict
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _changingPassword ? Icons.lock_outline : Icons.check,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(saveLabel, textAlign: TextAlign.center),
                        ),
                      ],
                    )
                  : Text(saveLabel),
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
          if (_changingPassword) ...[
            _securityBanner(),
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
