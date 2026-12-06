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

/// Ringkasan ketentuan penggunaan yang disetujui saat mendaftar.
const signupTerms = [
  (
    'Akun pribadi',
    'Satu akun untuk satu orang. Jaga kerahasiaan kata sandi; aktivitas di akunmu menjadi tanggung jawabmu.',
  ),
  (
    'Data yang kami simpan',
    'Nama, username, email, preferensi makanan, stok pantry, rencana makan, dan riwayat masak hanya dipakai untuk menjalankan fitur TAKARKUY dan tidak dijual ke pihak lain.',
  ),
  (
    'Harga, gizi, dan kedaluwarsa',
    'Estimasi harga, porsi, gizi, dan tanggal kedaluwarsa adalah perkiraan. Cek kembali sebelum belanja atau memasak.',
  ),
  (
    'Alergi tetap perlu dicek',
    'Filter alergi membantu menyaring resep, tetapi selalu periksa bahan dan label kemasan sebelum dikonsumsi.',
  ),
  (
    'Pemakaian wajar',
    'Jangan menyalahgunakan layanan, misalnya spam, otomatisasi berlebihan, atau konten yang melanggar hukum. Akun yang melanggar dapat dibatasi.',
  ),
  (
    'Persetujuan dapat dicabut',
    'Kamu bisa berhenti memakai TAKARKUY dan keluar dari akun kapan saja.',
  ),
];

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
  bool _acceptedTerms = false;
  bool _showTermsError = false;
  bool _submitted = false;
  bool _showPassword = false;
  bool _showConfirmation = false;
  Map<String, String> _serverErrors = {};

  bool get _hasErrors =>
      !_acceptedTerms ||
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
    final valid = _formKey.currentState!.validate();
    setState(() {
      _submitted = true;
      _showTermsError = !_acceptedTerms;
    });
    FocusScope.of(context).unfocus();
    if (!valid || !_acceptedTerms) {
      revealAuthError(_errorSummaryKey);
      return;
    }
    final auth = Provider.of<AuthState?>(context, listen: false);
    if (auth == null) {
      showAppSnackBar(context, 'Layanan akun belum tersedia.', error: true);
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
      showAppSnackBar(context, 'Akun berhasil dibuat. Silakan masuk.');
      context.go(AppRoutes.login);
      return;
    }
    setState(() {
      _serverErrors = auth.fieldErrors;
      _showTermsError = false;
    });
    if (_hasErrors) revealAuthError(_errorSummaryKey);
    showAppSnackBar(
      context,
      auth.error ?? 'Pendaftaran gagal. Coba lagi.',
      error: true,
    );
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

  void _showTerms() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Syarat & Ketentuan TAKARKUY'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (title, body) in signupTerms)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$title\n',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(text: body),
                    ],
                  ),
                  style: const TextStyle(color: AppColors.muted, fontSize: 14),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthState?>()?.isLoading == true;
    const gap = SizedBox(height: 14);
    return AmbientAuthScaffold(
      showBackButton: true,
      onBack: _back,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Form(
              key: _formKey,
              onChanged: _onFormChanged,
              autovalidateMode: _submitted
                  ? AutovalidateMode.always
                  : AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AuthHeading(
                    title: 'Buat Akun Baru',
                    subtitle: 'Satu akun untuk web dan aplikasi TAKARKUY.',
                  ),
                  const SizedBox(height: 28),
                  if (_submitted && _hasErrors) ...[
                    AuthErrorBanner(
                      key: _errorSummaryKey,
                      id: 'signup',
                      title: 'Periksa formulir',
                    ),
                    const SizedBox(height: 16),
                  ],
                  AuthPillField(
                    key: const ValueKey('signup-name'),
                    hint: 'Nama lengkap',
                    icon: Icons.badge_outlined,
                    controller: _name,
                    validator: (value) =>
                        _validation('name', SignupValidation.name(value)),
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
                    hint: 'Alamat email',
                    icon: Icons.mail_outline,
                    controller: _email,
                    validator: (value) =>
                        _validation('email', SignupValidation.email(value)),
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
                      SignupValidation.confirmation(value, _password.text),
                    ),
                    showErrors: _submitted,
                    obscure: !_showConfirmation,
                    onToggleObscure: () =>
                        setState(() => _showConfirmation = !_showConfirmation),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    autofillHints: const [AutofillHints.newPassword],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Checkbox(
                        value: _acceptedTerms,
                        semanticLabel:
                            'Setuju dengan Syarat & Ketentuan TAKARKUY',
                        activeColor: AppColors.green,
                        onChanged: (value) => setState(() {
                          _acceptedTerms = value ?? false;
                          _showTermsError = !_acceptedTerms;
                        }),
                        side: BorderSide(
                          color: _showTermsError
                              ? AppColors.danger
                              : AppColors.muted,
                          width: 1.5,
                        ),
                      ),
                      Expanded(
                        child: TextButton(
                          key: const ValueKey('signup-terms'),
                          onPressed: _showTerms,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            alignment: Alignment.centerLeft,
                            minimumSize: const Size(0, 48),
                          ),
                          child: const Text.rich(
                            TextSpan(
                              text: 'Saya setuju dengan ',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Syarat & Ketentuan',
                                  style: TextStyle(
                                    color: AppColors.green,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                                TextSpan(text: ' TAKARKUY.'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_showTermsError)
                    const Padding(
                      padding: EdgeInsets.only(left: 12, bottom: 8),
                      child: Text(
                        'Setujui syarat terlebih dahulu.',
                        style: TextStyle(color: AppColors.danger, fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 12),
                  AuthCtaButton(
                    label: 'Buat Akun',
                    loading: loading,
                    onPressed: _submit,
                    background: AppColors.green,
                    foreground: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  AuthFooterLink(
                    prompt: 'Sudah punya akun?',
                    action: 'Masuk',
                    onPressed: _goToLogin,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
