import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/async_state_view.dart';
import 'package:takarkuy_apk/features/akun/data/auth_state.dart';

import 'account_settings_page.dart';
import '../../../core/api/api_client.dart';

/// Ringkasan akun dari endpoint terproteksi serta aksi keluar yang mencabut token.
class AccountProfilePage extends StatefulWidget {
  const AccountProfilePage({super.key});

  @override
  State<AccountProfilePage> createState() => _AccountProfilePageState();
}

class _AccountProfilePageState extends State<AccountProfilePage> {
  static const _tabs = [
    (AccountSetting.account, 'Akun', Icons.manage_accounts_outlined),
    (AccountSetting.password, 'Keamanan', Icons.lock_outline),
    (AccountSetting.preferences, 'Preferensi', Icons.tune),
  ];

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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Keluar akun?'),
        content: const Text('Kamu yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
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

  int _tab = 0;

  Widget _settingsNavigation(ThemeData theme) {
    final dark = theme.brightness == Brightness.dark;
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF193127) : const Color(0xFFDDF5E9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          for (final (index, (_, label, icon)) in _tabs.indexed) ...[
            if (index > 0) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                selected: _tab == index,
                child: TextButton(
                  onPressed: () {
                    if (_tab == index) return;
                    FocusScope.of(context).unfocus();
                    setState(() => _tab = index);
                  },
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    backgroundColor: _tab == index ? scheme.surface : null,
                    foregroundColor: _tab == index
                        ? scheme.primary
                        : scheme.onSurface,
                    textStyle: theme.textTheme.labelLarge?.copyWith(
                      fontSize: 12,
                      fontWeight: _tab == index
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Icon(icon, size: 17),
                      Text(label, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _accountActions(ThemeData theme, AuthState auth) {
    final dark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final danger = dark ? const Color(0xFFFFACA6) : const Color(0xFFB42318);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: dark ? const Color(0xFF192D23) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.admin_panel_settings_outlined,
                  size: 22,
                  color: primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Aksi Akun',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _accountAction(
              theme: theme,
              label: 'Keluar',
              icon: Icons.logout,
              foreground: primary,
              background: dark
                  ? const Color(0xFF243A30)
                  : const Color(0xFFE2F8ED),
              onTap: auth.isLoading ? null : _logout,
            ),
            const SizedBox(height: 8),
            _accountAction(
              theme: theme,
              label: 'Hapus Akun',
              icon: Icons.delete_outline,
              foreground: danger,
              background: dark
                  ? const Color(0xFF402326)
                  : const Color(0xFFFFF0F1),
              onTap: _deleteAccount,
            ),
          ],
        ),
      ),
    );
  }

  Widget _accountAction({
    required ThemeData theme,
    required String label,
    required IconData icon,
    required Color foreground,
    required Color background,
    required VoidCallback? onTap,
  }) => ListTile(
    minTileHeight: 48,
    dense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    titleTextStyle: theme.textTheme.labelLarge?.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: foreground,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    tileColor: background,
    leading: Icon(icon, color: foreground, size: 20),
    title: Text(label),
    trailing: Icon(Icons.chevron_right, color: foreground, size: 18),
    onTap: onTap,
  );

  Future<void> _deleteAccount() async {
    final controller = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus akun?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Akun dan data terkait akan dihapus permanen. Masukkan kata sandi untuk melanjutkan.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Kata sandi saat ini',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus Akun'),
          ),
        ],
      ),
    );
    final password = controller.text;
    // Dialog closing animation may still use the controller.
    if (accepted != true || !mounted) return;
    try {
      await context.read<ApiClient>().post('/api/auth/delete/', {
        'current_password': password,
      });
      if (!mounted) return;
      await context.read<AuthState>().logout();
      if (mounted) context.go(AppRoutes.home);
    } on ApiException catch (error) {
      if (mounted) showAppSnackBar(context, error.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context).copyWith(
      scaffoldBackgroundColor: dark
          ? const Color(0xFF101E18)
          : const Color(0xFFE9FFF4),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF007452),
        brightness: dark ? Brightness.dark : Brightness.light,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF243A30) : const Color(0xFFE2F8ED),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          backgroundColor: const Color(0xFF00583F),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          title: Text(
            _tabs[_tab].$2,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          foregroundColor: theme.colorScheme.onSurface,
          centerTitle: true,
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_ios_new),
            onPressed: () => context.go(AppRoutes.dashboard),
          ),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 20),
              child: CircleAvatar(child: Icon(Icons.person_outline)),
            ),
          ],
        ),
        body: Consumer<AuthState>(
          builder: (context, auth, _) => !auth.isAuthenticated
              ? const SizedBox.shrink()
              : AsyncStateView(
                  loading: auth.profileLoading,
                  hasData: auth.profile != null,
                  error: auth.profileError,
                  onRetry: auth.loadProfile,
                  builder: (context) => SingleChildScrollView(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _settingsNavigation(theme),
                              const SizedBox(height: 18),
                              AccountSettingsPage(
                                key: ValueKey(
                                  '$_tab-${auth.profile!['version']}',
                                ),
                                setting: _tabs[_tab].$1,
                                profile: auth.profile!,
                                embedded: true,
                                onSaved: () async {
                                  showAppSnackBar(
                                    context,
                                    'Perubahan berhasil disimpan.',
                                  );
                                  await auth.loadProfile();
                                },
                              ),
                              if (_tab != 2) ...[
                                const SizedBox(height: 16),
                                _accountActions(theme, auth),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
