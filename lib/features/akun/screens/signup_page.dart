import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/ambient_auth_scaffold.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';

import '../auth_error_banner.dart';
import '../auth_field.dart';
import '../data/auth_state.dart';
import '../signup_validation.dart';

/// Halaman daftar akun Modul 3 (`/signup`).
class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _errorSummaryKey = GlobalKey();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _submitted = false;
  bool _showPassword = false;
  bool _showConfirmation = false;
  Map<String, String> _serverErrors = {};

  bool get _hasErrors =>
      [
        _validation('name', SignupValidation.name(_name.text)),
        _validation('username', SignupValidation.username(_username.text)),
        _validation('email', SignupValidation.email(_email.text)),
        _validation('password', SignupValidation.password(_password.text)),
        _validation(
          'confirmation',
          SignupValidation.confirmation(_confirmation.text, _password.text),
        ),
      ].any((error) => error != null) ||
      _serverErrors.isNotEmpty;

  String? _validation(String input, String? localError) {
    const fieldNames = {
      'name': 'full_name',
      'password': 'password1',
      'confirmation': 'password2',
    };
    return localError ?? _serverErrors[fieldNames[input] ?? input];
  }

  void _onFormChanged() {
    if (_submitted || _serverErrors.isNotEmpty) {
      setState(() => _serverErrors = {});
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _username,
      _email,
      _password,
      _confirmation,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (Provider.of<AuthState?>(context, listen: false)?.isLoading == true) {
      return; // ketuk ganda sebelum tombol sempat nonaktif
    }
    final valid = _formKey.currentState!.validate();
    setState(() {
      _submitted = true;
    });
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
    final success = await auth.register({
      'full_name': _name.text.trim(),
      'username': _username.text.trim(),
      'email': _email.text.trim(),
      'password1': _password.text,
      'password2': _confirmation.text,
    });
    if (!mounted) return;
    if (success) {
      showAppSnackBar(
        context,
        'Akun berhasil dibuat! Yuk, masuk sekarang.',
        success: true,
      );
      context.go(AppRoutes.login);
      return;
    }
    setState(() {
      _serverErrors = auth.fieldErrors;
    });
    if (_hasErrors) revealAuthError(_errorSummaryKey);
    // Tampilkan toast hanya jika tidak ada error spesifik di bawah kolom isian (hindari error ganda).
    if (auth.fieldErrors.isEmpty) {
      showAppSnackBar(
        context,
        auth.error ?? 'Gagal daftar. Coba lagi, ya.',
        error: true,
      );
    }
  }

  void _goToLogin() {
    final arguments = ModalRoute.of(context)?.settings.arguments;
    final fromLogin = arguments is Map && arguments['fromLogin'] == true;
    if (fromLogin && Navigator.canPop(context)) {
      Navigator.pop(context);
    } else if (GoRouter.maybeOf(context) != null) {
      context.go(AppRoutes.login);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  void _back() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else if (GoRouter.maybeOf(context) != null) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthState?>()?.isLoading == true;
    const gap = SizedBox(height: 14);
    return AmbientAuthScaffold(
      showBackButton: true,
      onBack: _back,
      headerHeightFactor: 0.18,
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 460,
                minHeight: (constraints.maxHeight - 32).clamp(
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
                            padding: const EdgeInsets.only(top: 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const AuthHeading(
                                  title: 'Buat Akun Baru',
                                  subtitle:
                                      'Satu akun untuk web dan aplikasi TAKARKUY.',
                                ),
                          const SizedBox(height: 24),
                          if (_submitted && _hasErrors) ...[
                            AuthErrorBanner(
                              key: _errorSummaryKey,
                              id: 'signup',
                              title: 'Cek lagi data pendaftaranmu',
                            ),
                            const SizedBox(height: 16),
                          ],
                          AuthPillField(
                            key: const ValueKey('signup-name'),
                            hint: 'Nama lengkap',
                            icon: Icons.badge_outlined,
                            controller: _name,
                            validator: (value) => _validation(
                              'name',
                              SignupValidation.name(value),
                            ),
                            showErrors: _submitted,
                            words: true,
                            autofillHints: const [AutofillHints.name],
                          ),
                          gap,
                          AuthPillField(
                            key: const ValueKey('signup-username'),
                            hint: 'Username',
                            icon: Icons.alternate_email,
                            controller: _username,
                            validator: (value) => _validation(
                              'username',
                              SignupValidation.username(value),
                            ),
                            showErrors: _submitted,
                            autofillHints: const [AutofillHints.newUsername],
                          ),
                          gap,
                          AuthPillField(
                            key: const ValueKey('signup-email'),
                            hint: 'Email',
                            icon: Icons.mail_outline,
                            controller: _email,
                            validator: (value) => _validation(
                              'email',
                              SignupValidation.email(value),
                            ),
                            showErrors: _submitted,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                          ),
                          gap,
                          AuthPillField(
                            key: const ValueKey('signup-password'),
                            hint: 'Kata sandi',
                            icon: Icons.lock_outline,
                            controller: _password,
                            validator: (value) => _validation(
                              'password',
                              SignupValidation.password(value),
                            ),
                            showErrors: _submitted,
                            obscure: !_showPassword,
                            onToggleObscure: () =>
                                setState(() => _showPassword = !_showPassword),
                            helper: SignupValidation.passwordHint,
                            autofillHints: const [AutofillHints.newPassword],
                          ),
                          gap,
                          AuthPillField(
                            key: const ValueKey('signup-confirmation'),
                            hint: 'Konfirmasi kata sandi',
                            icon: Icons.verified_user_outlined,
                            controller: _confirmation,
                            validator: (value) => _validation(
                              'confirmation',
                              SignupValidation.confirmation(
                                value,
                                _password.text,
                              ),
                            ),
                            showErrors: _submitted,
                            obscure: !_showConfirmation,
                            onToggleObscure: () => setState(
                              () => _showConfirmation = !_showConfirmation,
                            ),
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                            autofillHints: const [AutofillHints.newPassword],
                          ),
                          const SizedBox(height: 20),
                                AuthCtaButton(
                                  label: 'Buat Akun',
                                  loading: loading,
                                  onPressed: _submit,
                                  background: AppColors.green,
                                  foreground: AppColors.surface,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: AuthFooterLink(
                          prompt: 'Sudah punya akun?',
                          action: 'Masuk',
                          onPressed: _goToLogin,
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
