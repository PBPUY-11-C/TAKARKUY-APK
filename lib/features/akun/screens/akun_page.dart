import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/router/app_navigation.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/ambient_auth_scaffold.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';

import '../auth_error_banner.dart';
import '../auth_field.dart';
import '../data/auth_state.dart';

/// Halaman masuk Modul 3 (`/login`).
class AkunPage extends StatefulWidget {
  const AkunPage({super.key});

  @override
  State<AkunPage> createState() => _AkunPageState();
}

class _AkunPageState extends State<AkunPage> {
  final _formKey = GlobalKey<FormState>();
  final _errorSummaryKey = GlobalKey();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _rememberMe = false;
  bool _submitted = false;
  Map<String, String> _serverErrors = {};

  String? _identifierError(String? value) =>
      value == null || value.trim().isEmpty
      ? 'Email atau username wajib diisi.'
      : _serverErrors['username'];

  String? _passwordError(String? value) => value == null || value.isEmpty
      ? 'Kata sandi wajib diisi.'
      : _serverErrors['password'];

  bool get _hasErrors =>
      _identifierError(_identifier.text) != null ||
      _passwordError(_password.text) != null ||
      _serverErrors.isNotEmpty;

  void _onFormChanged() {
    if (_submitted || _serverErrors.isNotEmpty) {
      setState(() => _serverErrors = {});
    }
  }

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (Provider.of<AuthState?>(context, listen: false)?.isLoading == true) {
      return; // ketuk ganda sebelum tombol sempat nonaktif
    }
    setState(() => _submitted = true);
    final valid = _formKey.currentState!.validate();
    FocusScope.of(context).unfocus();
    if (!valid) {
      revealAuthError(_errorSummaryKey);
      return;
    }
    final auth = Provider.of<AuthState?>(context, listen: false);
    if (auth == null) {
      showAppSnackBar(context, 'Fitur akun lagi nggak bisa dipakai. Coba lagi nanti, ya.', error: true);
      return;
    }
    setState(() => _serverErrors = {});
    final success = await auth.login(
      _identifier.text,
      _password.text,
      rememberMe: _rememberMe,
    );
    if (!mounted) return;
    if (success) {
      context.go(AppRoutes.dashboard);
      return;
    }
    setState(() => _serverErrors = auth.fieldErrors);
    if (_hasErrors) revealAuthError(_errorSummaryKey);
    showAppSnackBar(
      context,
      auth.error ?? 'Gagal masuk. Cek lagi username dan kata sandimu.',
      error: true,
    );
  }

  void _back() {
    if (GoRouter.maybeOf(context) != null) {
      context.go(AppRoutes.home);
    } else {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthState?>()?.isLoading == true;
    return AmbientAuthScaffold(
      showBackButton: true,
      onBack: _back,
      headerHeightFactor: 0.24,
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 460,
                minHeight: (constraints.maxHeight - 28).clamp(
                  0,
                  double.infinity,
                ),
              ),
              child: IntrinsicHeight(
                child: Form(
                  key: _formKey,
                  onChanged: _onFormChanged,
                  autovalidateMode: _submitted
                      ? AutovalidateMode.always
                      : AutovalidateMode.disabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const AuthHeading(
                                  title: 'Masak hemat mulai dari dapurmu',
                                  subtitle:
                                      'Masuk untuk atur rencana makan dan stok Pantry-mu.',
                                ),
                          const SizedBox(height: 32),
                          if (_submitted && _hasErrors) ...[
                            AuthErrorBanner(
                              key: _errorSummaryKey,
                              id: 'login',
                              title: 'Cek lagi data masukmu',
                            ),
                            const SizedBox(height: 16),
                          ],
                          AuthPillField(
                            key: const ValueKey('login-identifier'),
                            hint: 'Username atau email',
                            icon: Icons.person_outline,
                            controller: _identifier,
                            validator: _identifierError,
                            showErrors: _submitted,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.username],
                          ),
                          const SizedBox(height: 16),
                          AuthPillField(
                            key: const ValueKey('login-password'),
                            hint: 'Kata sandi',
                            icon: Icons.lock_outline,
                            controller: _password,
                            validator: _passwordError,
                            showErrors: _submitted,
                            obscure: !_showPassword,
                            onToggleObscure: () =>
                                setState(() => _showPassword = !_showPassword),
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                            autofillHints: const [AutofillHints.password],
                          ),
                                const SizedBox(height: 10),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Transform.scale(
                                        scale: 0.85,
                                        alignment: Alignment.centerLeft,
                                        child: Switch(
                                          value: _rememberMe,
                                          onChanged: (value) => setState(
                                            () => _rememberMe = value,
                                          ),
                                          activeTrackColor: AppColors.green,
                                          activeThumbColor: AppColors.surface,
                                          inactiveTrackColor: AppColors.border,
                                          inactiveThumbColor: AppColors.surface,
                                          trackOutlineColor:
                                              const WidgetStatePropertyAll(
                                                Colors.transparent,
                                              ),
                                          materialTapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Ingat aku',
                                          style: TextStyle(
                                            color: AppColors.ink,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                          const SizedBox(height: 16),
                                AuthCtaButton(
                                  label: 'Masuk',
                                  loading: loading,
                                  onPressed: _submit,
                                  background: AppColors.lime,
                                  foreground: AppColors.green,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 28),
                        child: AuthFooterLink(
                          prompt: 'Belum punya akun?',
                          action: 'Daftar',
                          onPressed: () => openRoute(
                            context,
                            AppRoutes.signup,
                            extra: const {'fromLogin': true},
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
    );
  }
}
