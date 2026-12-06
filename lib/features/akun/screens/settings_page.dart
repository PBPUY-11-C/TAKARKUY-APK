import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/auth_state.dart';
import 'account_settings_page.dart';
import 'food_preference_fields.dart';

// shortcut: toggle Mode Gelap & Ukuran Teks belum ada karena tema MaterialApp dikunci di
// lib/main.dart + lib/core; tambahkan di sini setelah core menyediakan pengatur tema.

/// Pengaturan akun, dibuka dari ikon gear di halaman Akun.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _open(BuildContext context, AccountSetting setting) async {
    final profile = context.read<AuthState>().profile;
    if (profile == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AccountSettingsPage(setting: setting, profile: profile),
      ),
    );
    if (saved == true && context.mounted) {
      showAppSnackBar(context, 'Perubahan berhasil disimpan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthState>().profile;
    final items = [
      (
        Icons.person_outline,
        AccountSetting.account,
        AccountSetting.account.subtitle,
      ),
      (
        Icons.restaurant_menu,
        AccountSetting.preferences,
        preferenceSubtitle(profile?['preferences'] as Map?),
      ),
      (Icons.lock_outline, AccountSetting.password, 'Keamanan akun'),
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            const SettingsHeader(
              title: 'Pengaturan',
              subtitle: 'Sesuaikan tampilan dan preferensi dapurmu.',
            ),
            const SizedBox(height: 24),
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'AKUN & PREFERENSI',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            TakarCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final (index, (icon, setting, subtitle))
                      in items.indexed) ...[
                    if (index > 0)
                      const Divider(
                        height: 1,
                        indent: 72,
                        color: AppColors.border,
                      ),
                    ListTile(
                      minTileHeight: 64,
                      enabled: profile != null,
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
                        setting == AccountSetting.preferences
                            ? 'Preferensi Makanan & Alergi'
                            : setting.title,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        subtitle,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right,
                        color: AppColors.muted,
                      ),
                      onTap: () => _open(context, setting),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
