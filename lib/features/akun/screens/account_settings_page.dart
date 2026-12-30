import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/takar_aurora_background.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/brand_avatar.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/auth_state.dart';
import '../signup_validation.dart';
import 'food_preference_fields.dart';

enum AccountSetting {
  account('Edit Profil', 'Nama, username, email & avatar', 'profile', {
    'full_name',
    'username',
    'email',
    'avatar',
    'current_password',
  }),
  preferences(
    'Preferensi Makanan & Alergi',
    'Biar rekomendasi menu & rencana makan pas buat kamu.',
    'preferences',
    {'targets', 'meal_types', 'servings', 'allergens', 'avoided_ingredients'},
  ),
  password(
    'Ganti Kata Sandi',
    'Isi kata sandi lama, lalu buat yang baru.',
    'password',
    {'old_password', 'new_password1', 'new_password2'},
  );

  const AccountSetting(this.title, this.subtitle, this.endpoint, this.fields);

  final String title;
  final String subtitle;
  final String endpoint;

  /// Field server yang pesan errornya tampil langsung di formulir ini.
  final Set<String> fields;
}

/// Header halaman pengaturan: tombol kembali bulat, judul tebal, subjudul.
class SettingsHeader extends StatelessWidget {
  const SettingsHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title, subtitle;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Material(
        color: AppColors.surface,
        shape: CircleBorder(side: BorderSide(color: AppColors.border)),
        child: IconButton(
          tooltip: 'Kembali',
          icon: Icon(Icons.arrow_back, color: AppColors.ink),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(color: AppColors.muted, fontSize: 14),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Formulir Ubah Profil, Preferensi Makanan & Alergi, atau Ganti Kata Sandi.
/// Selesai menyimpan: profil dimuat ulang lewat [AuthState] lalu halaman ditutup dengan `true`.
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
  static const _preferenceGroups = ['targets', 'meal_types', 'allergens'];

  final _form = GlobalKey<FormState>();
  late Map<String, dynamic> _profile;
  final Map<String, dynamic> _values = {};
  final Map<String, String> _avoided = {};
  Map<String, Object> _initialPreferences = {};
  Map<String, String> _fieldErrors = {};

  /// Naik setiap profil dimuat ulang agar isian teks dibangun ulang dengan nilai server.
  int _generation = 0;
  bool _saving = false;
  bool _conflict = false;
  bool _passwordSubmitted = false;
  String? _conflictMessage;
  String? _emailDraft;
  final Set<String> _visiblePasswords = {};

  AccountSetting get _setting => widget.setting;
  bool get _changingPassword => _setting == AccountSetting.password;
  String get _newPassword => _values['new_password1'] as String? ?? '';
  bool get _emailChanged {
    final savedEmail = _profile['email']?.toString() ?? '';
    return (_emailDraft ?? savedEmail).trim().toLowerCase() != savedEmail;
  }

  @override
  void initState() {
    super.initState();
    _load(widget.profile);
  }

  void _load(Map<String, dynamic> profile) {
    _profile = profile;
    final preferences = profile['preferences'] as Map? ?? const {};
    _values
      ..clear()
      ..addAll(profile);
    if (!avatars.containsKey(_values['avatar'])) _values['avatar'] = 'initials';
    for (final key in _preferenceGroups) {
      _values[key] = (preferences[key] as List? ?? const [])
          .whereType<String>()
          .toSet();
    }
    _values['servings'] = (int.tryParse('${preferences['servings']}') ?? 1)
        .clamp(1, 10);
    _avoided.clear();
    for (final item
        in preferences['avoided_ingredients'] as List? ?? const []) {
      if (item is Map && item['code'] is String) {
        _avoided[item['code'] as String] =
            item['name']?.toString() ?? item['code'] as String;
      }
    }
    _initialPreferences = _preferenceSnapshot();
    _fieldErrors = {};
    _conflict = false;
    _conflictMessage = null;
    _emailDraft = null;
    _passwordSubmitted = false;
    _visiblePasswords.clear();
    _generation++;
  }

  Map<String, Object> _preferenceSnapshot() => {
    for (final key in _preferenceGroups) key: {...(_values[key] as Set)},
    'servings': _values['servings'] as int,
    'avoided_ingredients': {..._avoided.keys},
  };

  int get _changeCount {
    final now = _preferenceSnapshot();
    return now.keys.where((key) {
      final before = _initialPreferences[key], after = now[key];
      return before is Set ? !setEquals(before, after as Set) : before != after;
    }).length;
  }

  Future<void> _save() async {
    if (_saving || _conflict) return;
    if (_fieldErrors.isNotEmpty) {
      // forceErrorText lama masih menempel sampai frame berikutnya dan membuat validate() gagal diam-diam.
      setState(() => _fieldErrors = {});
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || _saving) return;
    }
    setState(() {
      if (_changingPassword) _passwordSubmitted = true;
    });
    if (_setting == AccountSetting.preferences) {
      final missing = {
        if ((_values['targets'] as Set).isEmpty)
          'targets': 'Pilih minimal satu target gizi.',
        if ((_values['meal_types'] as Set).isEmpty)
          'meal_types': 'Pilih minimal satu waktu makan.',
      };
      if (missing.isNotEmpty) {
        setState(() => _fieldErrors = missing);
        return;
      }
    }
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    final body = switch (_setting) {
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
        for (final key in _preferenceGroups)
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
    final api = context.read<ApiClient>();
    final auth = Provider.of<AuthState?>(context, listen: false);
    setState(() => _saving = true);
    try {
      final path = '/api/auth/${_setting.endpoint}/';
      // Ganti kata sandi adalah aksi (POST); profil & preferensi diubah sebagian (PATCH).
      final response = await (_setting == AccountSetting.password
          ? api.post(path, body)
          : api.patch(path, body));
      if (_changingPassword &&
          response is Map &&
          response['token'] is String &&
          (response['token'] as String).isNotEmpty) {
        await auth?.replaceToken(response['token'] as String);
      }
      // Server menaikkan `version` setiap simpan, termasuk ganti kata sandi.
      await auth?.loadProfile();
      if (mounted) Navigator.maybePop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      final fields = {
        for (final MapEntry(:key, :value) in (error.fields ?? {}).entries)
          key: _firstMessage(value),
      };
      // Django menjawab 409 juga untuk kata sandi saat ini yang salah saat ganti email.
      if (error.statusCode == 409 &&
          _emailChanged &&
          fields.isEmpty &&
          error.message.contains('Kata sandi')) {
        fields['current_password'] = error.message;
      }
      setState(() {
        _fieldErrors = fields;
        _conflict = error.statusCode == 409 && fields.isEmpty;
        _conflictMessage = error.message;
      });
      if (!_conflict && !fields.keys.any(_setting.fields.contains)) {
        showAppSnackBar(context, error.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// 409: muat ulang profil dari server lalu segarkan isi form, halaman tetap terbuka.
  Future<void> _reload() async {
    final auth = Provider.of<AuthState?>(context, listen: false);
    setState(() => _saving = true);
    final loaded = await auth?.loadProfile() ?? false;
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (loaded && auth!.profile != null) _load(auth.profile!);
    });
    if (!loaded) {
      showAppSnackBar(
        context,
        auth?.profileError ?? 'Profil gagal dimuat ulang. Coba lagi, ya.',
        error: true,
      );
    }
  }

  static String _firstMessage(dynamic value) {
    while (value is List && value.isNotEmpty) {
      value = value.first;
    }
    if (value is Map && value['message'] != null) return '${value['message']}';
    return value?.toString() ?? 'Cek lagi isian ini, ya.';
  }

  Widget _field(
    String key,
    String label, {
    bool secret = false,
    IconData icon = Icons.person_outline,
    String? helper,
  }) {
    final visible = _visiblePasswords.contains(key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: KeyedSubtree(
        key: ValueKey('account-$key'),
        child: TextFormField(
          key: ValueKey(_generation),
          initialValue: secret ? null : _values[key]?.toString(),
          forceErrorText: _fieldErrors[key],
          style: TextStyle(color: AppColors.ink, fontSize: 14),
          decoration: InputDecoration(
            labelText: label,
            helperText: helper,
            helperMaxLines: 2,
            errorMaxLines: 3,
            prefixIcon: Icon(icon, size: 20),
            suffixIcon: secret
                ? IconButton(
                    tooltip: visible
                        ? 'Sembunyikan ${label.toLowerCase()}'
                        : 'Tampilkan ${label.toLowerCase()}',
                    icon: Icon(
                      visible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: AppColors.green,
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
          enabled: !_saving && !_conflict,
          autovalidateMode: _changingPassword && _passwordSubmitted
              ? AutovalidateMode.always
              : AutovalidateMode.disabled,
          validator: (value) {
            if (key == 'new_password1') return SignupValidation.password(value);
            if (key == 'new_password2') {
              return SignupValidation.confirmation(value, _newPassword);
            }
            final text = value ?? '';
            return (secret ? text.isEmpty : text.trim().isEmpty)
                ? 'Wajib diisi.'
                : null;
          },
          onChanged: (value) => setState(() {
            _fieldErrors.remove(key);
            if (_changingPassword) _values[key] = value;
            if (key == 'email') {
              _emailDraft = value;
              if (!_emailChanged) _visiblePasswords.remove('current_password');
            }
          }),
          onSaved: (value) =>
              _values[key] = secret ? value ?? '' : value?.trim(),
        ),
      ),
    );
  }

  void _togglePreference(String group, String value) {
    final selected = _values[group] as Set<String>;
    setState(() {
      _fieldErrors.remove(group);
      if (selected.contains(value)) {
        // Server menolak target/waktu makan kosong; cegah di sini agar pilihan terakhir tetap.
        if (selected.length == 1 && group != 'allergens') {
          _fieldErrors[group] = group == 'targets'
              ? 'Pilih minimal satu target gizi.'
              : 'Pilih minimal satu waktu makan.';
        } else {
          selected.remove(value);
        }
        return;
      }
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
    final username = _profile['username']?.toString() ?? '';
    final name = _profile['full_name']?.toString().trim() ?? '';
    final displayName = name.isNotEmpty ? name : username;
    final selected = _values['avatar'] as String;
    return TakarCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BrandAvatar(avatarKey: selected, name: displayName, size: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Avatar: ${avatars[selected]}',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final MapEntry(:key, :value) in avatars.entries)
                Semantics(
                  button: true,
                  selected: selected == key,
                  label: 'Avatar $value',
                  excludeSemantics: true,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _saving || _conflict
                        ? null
                        : () => setState(() {
                            _values['avatar'] = key;
                            _fieldErrors.remove('avatar');
                          }),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected == key
                              ? AppColors.green
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: BrandAvatar(
                        avatarKey: key,
                        name: displayName,
                        size: 42,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (_fieldErrors['avatar'] case final message?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                message,
                style: TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _conflictPanel() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.dangerSoft,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            _conflictMessage ?? 'Profilmu baru saja diubah dari perangkat lain.',
            style: TextStyle(
              color: AppColors.danger,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _saving ? null : _reload,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.green,
            foregroundColor: AppColors.surface,
          ),
          icon: const Icon(Icons.refresh),
          label: const Text('Muat Ulang Profil'),
        ),
      ],
    ),
  );

  /// Bar mengambang `• X perubahan · Batal · Simpan` untuk preferensi.
  Widget _changeBar() {
    if (_conflict) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: _conflictPanel(),
      );
    }
    final changes = _changeCount;
    return _SlideInBar(
      visible: changes > 0,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.fromLTRB(18, 6, 6, 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.border),
          boxShadow: [AppColors.cardShadow],
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.green,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '$changes perubahan',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: _saving ? null : () => setState(() => _load(_profile)),
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.green,
                foregroundColor: AppColors.surface,
                minimumSize: const Size(96, 48),
              ),
              child: Text(_saving ? 'Menyimpan…' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPreferences = _setting == AccountSetting.preferences;
    final enabled = !_saving && !_conflict;
    return TakarAuroraBackground(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      bottomNavigationBar: isPreferences ? SafeArea(child: _changeBar()) : null,
      body: SafeArea(
        child: Form(
          key: _form,
          // Bukan ListView: isian di luar layar harus tetap ada agar validate/save mencakupnya.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SettingsHeader(
                  title: _setting.title,
                  subtitle: _setting.subtitle,
                ),
                const SizedBox(height: 20),
                if (_setting == AccountSetting.account) ...[
                  _avatarPicker(),
                  const SizedBox(height: 20),
                  _field(
                    'full_name',
                    'Nama lengkap',
                    icon: Icons.badge_outlined,
                  ),
                  _field('username', 'Username', icon: Icons.alternate_email),
                  _field('email', 'Email', icon: Icons.mail_outline),
                  if (_emailChanged)
                    _field(
                      'current_password',
                      'Verifikasi perubahan email',
                      secret: true,
                      icon: Icons.lock_outline,
                      helper: 'Isi kata sandimu saat ini untuk konfirmasi.',
                    ),
                ],
                if (isPreferences)
                  FoodPreferenceFields(
                    key: ValueKey(_generation),
                    targets: _values['targets'] as Set<String>,
                    meals: _values['meal_types'] as Set<String>,
                    allergens: _values['allergens'] as Set<String>,
                    servings: _values['servings'] as int,
                    avoided: _avoided,
                    ingredients: _profile['ingredient_choices'] as List?,
                    enabled: enabled,
                    errors: _fieldErrors,
                    onToggle: _togglePreference,
                    onServingsChanged: (count) => setState(() {
                      _fieldErrors.remove('servings');
                      _values['servings'] = count;
                    }),
                    onAdd: (code, name) => setState(() {
                      _fieldErrors.remove('avoided_ingredients');
                      _avoided[code] = name;
                    }),
                    onRemove: (code) => setState(() {
                      _fieldErrors.remove('avoided_ingredients');
                      _avoided.remove(code);
                    }),
                  ),
                if (_changingPassword) ...[
                  _field(
                    'old_password',
                    'Kata sandi lama',
                    secret: true,
                    icon: Icons.lock_outline,
                  ),
                  _field(
                    'new_password1',
                    'Kata sandi baru',
                    secret: true,
                    icon: Icons.key_outlined,
                    helper: SignupValidation.passwordHint,
                  ),
                  _field(
                    'new_password2',
                    'Konfirmasi kata sandi baru',
                    secret: true,
                    icon: Icons.verified_user_outlined,
                  ),
                ],
                if (!isPreferences) ...[
                  const SizedBox(height: 8),
                  if (_conflict)
                    _conflictPanel()
                  else
                    FilledButton(
                      onPressed: enabled ? _save : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: AppColors.surface,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: Text(
                        _saving
                            ? 'Menyimpan…'
                            : _changingPassword
                            ? 'Simpan Kata Sandi'
                            : 'Simpan Profil',
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}

/// Bar yang meluncur naik + memudar saat muncul, lalu turun + hilang dari pohon
/// (semantik & ketukan) setelah animasi keluar selesai.
class _SlideInBar extends StatefulWidget {
  const _SlideInBar({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  State<_SlideInBar> createState() => _SlideInBarState();
}

class _SlideInBarState extends State<_SlideInBar> {
  late bool _mounted = widget.visible;
  late bool _shown = widget.visible;

  /// Isi terakhir yang terlihat, tetap dipakai selama animasi keluar.
  late Widget _child = widget.child;

  @override
  void didUpdateWidget(_SlideInBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible) _child = widget.child;
    if (widget.visible == oldWidget.visible) return;
    if (widget.visible) {
      // Dipasang dulu di posisi tersembunyi, baru meluncur masuk pada frame berikutnya.
      _mounted = true;
      _shown = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.visible) setState(() => _shown = true);
      });
    } else {
      _shown = false;
    }
  }

  void _onEnd() {
    if (!_shown && mounted) setState(() => _mounted = false);
  }

  @override
  Widget build(BuildContext context) {
    // Gerakan dikurangi: langsung tampil/hilang tanpa animasi.
    if (TakarMotion.reduced(context)) {
      return widget.visible ? widget.child : const SizedBox.shrink();
    }
    if (!_mounted) return const SizedBox.shrink();
    final duration = TakarMotion.switcher;
    return IgnorePointer(
      ignoring: !_shown,
      child: ExcludeSemantics(
        excluding: !_shown,
        child: AnimatedSlide(
          offset: _shown ? Offset.zero : const Offset(0, 1),
          duration: duration,
          curve: TakarMotion.curve,
          child: AnimatedOpacity(
            opacity: _shown ? 1 : 0,
            duration: duration,
            curve: TakarMotion.curve,
            onEnd: _onEnd,
            child: _child,
          ),
        ),
      ),
    );
  }
}
