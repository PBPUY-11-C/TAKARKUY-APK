import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/router/app_navigation.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/takar_aurora_background.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/core/widgets/brand_avatar.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';

import 'food_preference_fields.dart';
import 'settings_page.dart';

/// Tab Akun (`/account`): ringkasan profil, preferensi makanan, pintasan dapur, dan Keluar.
class AccountProfilePage extends StatefulWidget {
  const AccountProfilePage({super.key});

  @override
  State<AccountProfilePage> createState() => _AccountProfilePageState();
}

class _AccountProfilePageState extends State<AccountProfilePage> {
  bool? _wasVisible;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthState>().loadProfile();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (_wasVisible == false && visible) {
      final auth = context.read<AuthState>();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && auth.isAuthenticated) auth.loadProfile();
      });
    }
    _wasVisible = visible;
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu yakin mau keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.surface,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final auth = context.read<AuthState>();
    final success = await auth.logout();
    if (!mounted) return;
    context.go(AppRoutes.home);
    if (!success && auth.error != null) {
      showAppSnackBar(context, auth.error!, error: true);
    }
  }

  static const _avatarOptions = <String, String>{
    'initials': 'Inisial',
    'takar': 'Si Takar',
    'chef': 'Koki',
    'rice': 'Nasi',
    'leaf': 'Daun',
    'tempe': 'Tempe',
    'carrot': 'Wortel',
  };

  bool _updatingAvatar = false;

  Future<void> _pickAvatar(Map<String, dynamic> profile) async {
    if (_updatingAvatar) return;
    final current = profile['avatar']?.toString() ?? 'initials';
    final name = profile['full_name']?.toString().trim() ?? '';
    final username = profile['username']?.toString() ?? '';
    final displayName = name.isEmpty ? username : name;

    final selected = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Pilih Avatar Profil',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final entry in _avatarOptions.entries)
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.pop(sheetContext, entry.key),
                      child: SizedBox(
                        width: 78,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: current == entry.key
                                      ? AppColors.green
                                      : AppColors.border,
                                  width: current == entry.key ? 2.5 : 1.2,
                                ),
                              ),
                              child: BrandAvatar(
                                avatarKey: entry.key == 'initials'
                                    ? null
                                    : entry.key,
                                name: displayName,
                                size: 56,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              entry.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: current == entry.key
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: current == entry.key
                                    ? AppColors.green
                                    : AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (selected == null || selected == current || !mounted) return;
    final api = context.read<ApiClient?>();
    if (api == null) return;
    final auth = context.read<AuthState>();
    setState(() => _updatingAvatar = true);
    try {
      await api.patch('/api/auth/profile/', {
        'full_name': profile['full_name'] ?? '',
        'username': profile['username'] ?? '',
        'email': profile['email'] ?? '',
        'avatar': selected,
        'version': profile['version'],
      });
      await auth.loadProfile();
      if (mounted) {
        showAppSnackBar(context, 'Avatar profil diperbarui', success: true);
      }
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _updatingAvatar = false);
    }
  }

  void _openSettings() => Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    return TakarAuroraBackground(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Akun',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  Material(
                    color: AppColors.surface,
                    shape: CircleBorder(
                      side: BorderSide(color: AppColors.border),
                    ),
                    child: IconButton(
                      tooltip: 'Pengaturan',
                      icon: Icon(
                        Icons.settings_outlined,
                        color: AppColors.ink,
                      ),
                      onPressed: auth.profile == null ? null : _openSettings,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: !auth.isAuthenticated
                  ? const SizedBox.shrink()
                  : AsyncStateView(
                      loading: auth.profileLoading,
                      hasData: auth.profile != null,
                      // Profil yang sudah ada tetap tampil (termasuk tombol Keluar) walau muat ulang gagal.
                      error: auth.profile == null ? auth.profileError : null,
                      onRetry: auth.loadProfile,
                      builder: (context) => _ProfileSummary(
                        profile: auth.profile!,
                        loggingOut: auth.isLoading,
                        onEditAvatar: () => _pickAvatar(auth.profile!),
                        onLogout: _logout,
                      ),
                    ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _ProfileSummary extends StatelessWidget {
  const _ProfileSummary({
    required this.profile,
    required this.loggingOut,
    required this.onEditAvatar,
    required this.onLogout,
  });

  final Map<String, dynamic> profile;
  final bool loggingOut;
  final VoidCallback onEditAvatar;
  final VoidCallback onLogout;

  TextStyle get _caption => TextStyle(
    color: AppColors.muted,
    fontSize: 12,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.8,
  );

  @override
  Widget build(BuildContext context) {
    final preferences = profile['preferences'] as Map? ?? const {};
    List list(String key) => preferences[key] as List? ?? const [];
    final username = profile['username']?.toString() ?? '';
    final name = profile['full_name']?.toString().trim() ?? '';
    final avoided = [
      for (final item in list('avoided_ingredients'))
        if (item is Map && item['name'] != null) '${item['name']}',
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 108),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Semantics(
              button: true,
              label: 'Ubah avatar profil',
              child: GestureDetector(
                onTap: onEditAvatar,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: AppColors.pink, width: 2.5),
                        ),
                      ),
                      child: BrandAvatar(
                        avatarKey: profile['avatar']?.toString(),
                        name: name.isEmpty ? username : name,
                        size: 88,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 4,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.green,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.surface,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          Icons.edit_rounded,
                          size: 14,
                          color: AppColors.onGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name.isEmpty ? username : name,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (username.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '@$username',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 14),
            ),
          ],
          const SizedBox(height: 20),
          TakarCard(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                _stat('${preferences['servings'] ?? 1}', 'Porsi'),
                _divider,
                _stat('${list('meal_types').length}', 'Waktu Makan'),
                _divider,
                _stat('${list('allergens').length}', 'Alergi'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TakarCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PREFERENSI MAKANANMU', style: _caption),
                _tags(
                  'Target Gizi',
                  selectedLabels(targetLabels, list('targets')),
                  StatusPillTone.safe,
                ),
                _tags(
                  'Waktu Makan',
                  selectedLabels(mealLabels, list('meal_types')),
                  StatusPillTone.safe,
                ),
                _tags('Alergi', [
                  ...selectedLabels(allergenLabels, list('allergens')),
                  ...avoided,
                ], StatusPillTone.warn),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TakarCard(
            padding: const EdgeInsets.only(top: 16, bottom: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text('DAPUR & LOKASI', style: _caption),
                ),
                _menu(
                  context,
                  Icons.menu_book_outlined,
                  'Resepku',
                  AppRoutes.myRecipes,
                ),
                Divider(height: 1, indent: 72, color: AppColors.border),
                _menu(
                  context,
                  Icons.storefront_outlined,
                  'Pasar Terdekat',
                  AppRoutes.markets,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextButton.icon(
            onPressed: loggingOut ? null : onLogout,
            style: TextButton.styleFrom(
              backgroundColor: AppColors.dangerSoft,
              foregroundColor: AppColors.danger,
              minimumSize: const Size.fromHeight(52),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  Widget get _divider => SizedBox(
    height: 36,
    child: VerticalDivider(width: 1, color: AppColors.border),
  );

  Widget _stat(String value, String label) => Expanded(
    child: Semantics(
      container: true,
      label: '$value $label',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    ),
  );

  Widget _tags(String label, List<String> values, StatusPillTone tone) =>
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (values.isEmpty)
              Text(
                'Belum diatur',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in values)
                    StatusPill(label: value, tone: tone),
                ],
              ),
          ],
        ),
      );

  Widget _menu(
    BuildContext context,
    IconData icon,
    String title,
    String route,
  ) => ListTile(
    minTileHeight: 60,
    leading: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: AppColors.green, size: 22),
    ),
    title: Text(
      title,
      style: TextStyle(
        color: AppColors.ink,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    ),
    trailing: Icon(Icons.chevron_right, color: AppColors.muted),
    onTap: () => openRoute(context, route),
  );
}
