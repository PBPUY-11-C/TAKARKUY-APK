import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/router/app_navigation.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthState>().loadProfile();
    });
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar akun?'),
        content: const Text('Kamu yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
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

  void _openSettings() => Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                children: [
                  const Expanded(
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
                    shape: const CircleBorder(
                      side: BorderSide(color: AppColors.border),
                    ),
                    child: IconButton(
                      tooltip: 'Pengaturan',
                      icon: const Icon(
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
                      error: auth.profileError,
                      onRetry: auth.loadProfile,
                      builder: (context) => _ProfileSummary(
                        profile: auth.profile!,
                        loggingOut: auth.isLoading,
                        onLogout: _logout,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileSummary extends StatelessWidget {
  const _ProfileSummary({
    required this.profile,
    required this.loggingOut,
    required this.onLogout,
  });

  final Map<String, dynamic> profile;
  final bool loggingOut;
  final VoidCallback onLogout;

  static const _caption = TextStyle(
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
    final email = profile['email']?.toString() ?? '';
    final name = profile['full_name']?.toString().trim() ?? '';
    final avoided = [
      for (final item in list('avoided_ingredients'))
        if (item is Map && item['name'] != null) '${item['name']}',
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.fromBorderSide(
                      BorderSide(color: AppColors.green, width: 2),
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
                  child: Semantics(
                    label: 'Akun terverifikasi',
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: AppColors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surface, width: 2),
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 15,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name.isEmpty ? username : name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (username.isNotEmpty) '@$username',
              if (email.isNotEmpty) email,
            ].join(' · '),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 14),
          ),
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
                const Text('PREFERENSI MAKANANMU', style: _caption),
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
                _tags('Alergi & Hindari', [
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
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text('DAPUR & LOKASI', style: _caption),
                ),
                _menu(
                  context,
                  Icons.menu_book_outlined,
                  'Resep Saya',
                  AppRoutes.myRecipes,
                ),
                const Divider(height: 1, indent: 72, color: AppColors.border),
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

  static const _divider = SizedBox(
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
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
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
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (values.isEmpty)
              const Text(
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
      style: const TextStyle(
        color: AppColors.ink,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    ),
    trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
    onTap: () => openRoute(context, route),
  );
}
