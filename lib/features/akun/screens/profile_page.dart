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
            _tab == 2 ? 'Preferensi' : 'Akun',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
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
                              SegmentedButton<int>(
                                style: ButtonStyle(
                                  side: const WidgetStatePropertyAll(
                                    BorderSide.none,
                                  ),
                                  padding: const WidgetStatePropertyAll(
                                    EdgeInsets.symmetric(horizontal: 6),
                                  ),
                                  backgroundColor:
                                      WidgetStateProperty.resolveWith(
                                        (states) =>
                                            states.contains(
                                              WidgetState.selected,
                                            )
                                            ? theme.colorScheme.surface
                                            : theme
                                                  .colorScheme
                                                  .surfaceContainerHighest,
                                      ),
                                  foregroundColor: WidgetStatePropertyAll(
                                    theme.colorScheme.onSurface,
                                  ),
                                ),
                                segments: const [
                                  ButtonSegment(value: 0, label: Text('Akun')),
                                  ButtonSegment(
                                    value: 1,
                                    label: Text('Keamanan'),
                                  ),
                                  ButtonSegment(
                                    value: 2,
                                    label: Text('Preferensi'),
                                  ),
                                ],
                                selected: {_tab},
                                showSelectedIcon: false,
                                onSelectionChanged: (values) =>
                                    setState(() => _tab = values.first),
                              ),
                              const SizedBox(height: 18),
                              AccountSettingsPage(
                                key: ValueKey(
                                  '$_tab-${auth.profile!['version']}',
                                ),
                                setting: [
                                  AccountSetting.account,
                                  AccountSetting.password,
                                  AccountSetting.preferences,
                                ][_tab],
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
                              if (_tab != 2) const SizedBox(height: 24),
                              if (_tab != 2)
                                Card(
                                  elevation: 0,
                                  color: dark
                                      ? const Color(0xFF192D23)
                                      : Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          'Aksi & Keamanan Akun',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        const SizedBox(height: 16),
                                        ListTile(
                                          dense: true,
                                          minTileHeight: 48,
                                          titleTextStyle: theme
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          tileColor: dark
                                              ? const Color(0xFF243A30)
                                              : const Color(0xFFE2F8ED),
                                          leading: const Icon(
                                            Icons.logout,
                                            size: 18,
                                          ),
                                          title: const Text('Keluar'),
                                          trailing: const Icon(
                                            Icons.chevron_right,
                                            size: 18,
                                          ),
                                          onTap: auth.isLoading
                                              ? null
                                              : _logout,
                                        ),
                                        const SizedBox(height: 12),
                                        ListTile(
                                          dense: true,
                                          minTileHeight: 48,
                                          titleTextStyle: theme
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: dark
                                                    ? const Color(0xFFFFACA6)
                                                    : const Color(0xFFB42318),
                                              ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          tileColor: dark
                                              ? const Color(0xFF402326)
                                              : const Color(0xFFFFF0F1),
                                          textColor: dark
                                              ? const Color(0xFFFFACA6)
                                              : const Color(0xFFB42318),
                                          iconColor: dark
                                              ? const Color(0xFFFFACA6)
                                              : const Color(0xFFB42318),
                                          leading: const Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                          ),
                                          title: const Text('Hapus Akun'),
                                          trailing: const Icon(
                                            Icons.chevron_right,
                                            size: 18,
                                          ),
                                          onTap: _deleteAccount,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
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
