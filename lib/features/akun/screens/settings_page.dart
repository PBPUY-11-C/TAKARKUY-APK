import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/theme/app_appearance.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/takar_aurora_background.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/auth_state.dart';
import 'account_settings_page.dart';
import 'food_preference_fields.dart';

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
      showAppSnackBar(context, 'Perubahan tersimpan.', success: true);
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
      (Icons.lock_outline, AccountSetting.password, 'Keamanan Akun'),
    ];
    return TakarAuroraBackground(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            const SettingsHeader(
              title: 'Pengaturan',
              subtitle: 'Sesuaikan tampilan dan preferensi dapurmu.',
            ),
            const SizedBox(height: 24),
            const _SectionLabel('TAMPILAN'),
            const _AppearanceCard(),
            const SizedBox(height: 24),
            Padding(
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
                      Divider(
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
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        subtitle,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                        ),
                      ),
                      trailing: Icon(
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
    ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          color: AppColors.muted,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// Mode Gelap/Terang dan 4 pilihan ukuran teks `Aa`, berlaku untuk seluruh aplikasi.
class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context) {
    final appearance = context.watch<AppAppearanceController?>();
    if (appearance == null) return const SizedBox.shrink();
    return TakarCard(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            value: appearance.isDark,
            onChanged: appearance.setDark,
            activeThumbColor: AppColors.surface,
            activeTrackColor: AppColors.green,
            secondary: Icon(
              appearance.isDark ? Icons.dark_mode : Icons.light_mode_outlined,
              color: AppColors.green,
            ),
            title: Text(
              'Mode Gelap',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              appearance.isDark
                  ? 'Tampilan gelap aktif'
                  : 'Tampilan terang aktif',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ),
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: AppColors.border,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Text(
              'Ukuran Teks',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final (index, size) in AppTextSize.values.indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _TextSizeOption(
                        size: size,
                        glyphSize: 13.0 + index * 3,
                        selected: appearance.textSize == size,
                        onTap: () => appearance.setTextSize(size),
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
}

class _TextSizeOption extends StatelessWidget {
  const _TextSizeOption({
    required this.size,
    required this.glyphSize,
    required this.selected,
    required this.onTap,
  });

  final AppTextSize size;
  final double glyphSize;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.green : AppColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Ukuran teks ${size.label}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 72),
          decoration: BoxDecoration(
            color: selected ? AppColors.sageSoft : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.input),
            border: Border.all(
              color: selected ? AppColors.green : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Glyph tidak ikut diskalakan agar urutan ukuran tetap terlihat jelas.
              Text(
                'Aa',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  color: color,
                  fontSize: glyphSize,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                size.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
