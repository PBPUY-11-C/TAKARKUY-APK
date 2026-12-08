import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';

/// Isian full-pill layar masuk/daftar: tinggi 56, placeholder sebagai label, tanpa label bertumpuk.
class AuthPillField extends StatelessWidget {
  const AuthPillField({
    super.key,
    required this.hint,
    required this.icon,
    required this.controller,
    required this.validator,
    this.showErrors = false,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.obscure = false,
    this.onToggleObscure,
    this.helper,
    this.words = false,
  });

  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final bool showErrors;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool obscure;

  /// Bila diisi, kolom ini kata sandi dengan tombol mata.
  final VoidCallback? onToggleObscure;
  final String? helper;

  /// Kapitalisasi tiap kata, untuk nama lengkap.
  final bool words;

  @override
  Widget build(BuildContext context) {
    final invalid = showErrors && validator(controller.text) != null;
    final secret = onToggleObscure != null;
    OutlineInputBorder pill(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: color, width: width),
        );
    return TextFormField(
      controller: controller,
      validator: validator,
      onFieldSubmitted: onSubmitted,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      obscureText: obscure,
      keyboardType: secret ? TextInputType.visiblePassword : keyboardType,
      autocorrect: words,
      enableSuggestions: !secret,
      textCapitalization: words
          ? TextCapitalization.words
          : TextCapitalization.none,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      style: TextStyle(color: AppColors.ink, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        errorMaxLines: 3,
        constraints: const BoxConstraints(minHeight: 56),
        hintStyle: TextStyle(color: AppColors.muted, fontSize: 14),
        helperStyle: TextStyle(color: AppColors.muted, fontSize: 12),
        errorStyle: TextStyle(color: AppColors.danger, fontSize: 12),
        prefixIcon: Icon(
          icon,
          size: 20,
          color: invalid ? AppColors.danger : AppColors.muted,
        ),
        suffixIcon: secret
            ? IconButton(
                tooltip:
                    '${obscure ? 'Tampilkan' : 'Sembunyikan'} ${hint.toLowerCase()}',
                onPressed: onToggleObscure,
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AppColors.green,
                ),
              )
            : null,
        filled: true,
        fillColor: invalid ? AppColors.dangerSoft : AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        border: pill(AppColors.border),
        enabledBorder: pill(AppColors.border),
        focusedBorder: pill(AppColors.green, 1.5),
        errorBorder: pill(AppColors.danger),
        focusedErrorBorder: pill(AppColors.danger, 1.5),
      ),
    );
  }
}

/// Tombol CTA pill penuh selebar formulir, tinggi 56.
class AuthCtaButton extends StatelessWidget {
  const AuthCtaButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
    required this.background,
    required this.foreground,
  });

  final String label;
  final bool loading;
  final VoidCallback onPressed;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: loading ? null : onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      minimumSize: const Size.fromHeight(56),
      shape: const StadiumBorder(),
      elevation: 0,
      textStyle: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 16, fontWeight: FontWeight.w800),
    ),
    child: loading
        ? SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: foreground,
              semanticsLabel: 'Memproses…',
            ),
          )
        : Text(label),
  );
}

/// Baris tautan bawah, mis. "Belum punya akun? Daftar".
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.prompt,
    required this.action,
    required this.onPressed,
  });

  final String prompt, action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        prompt,
        style: TextStyle(color: AppColors.muted, fontSize: 14),
      ),
      TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.green,
          minimumSize: const Size(48, 48),
        ),
        child: Text(
          action,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
      ),
    ],
  );
}

/// Judul + subjudul tengah layar auth.
class AuthHeading extends StatelessWidget {
  const AuthHeading({super.key, required this.title, required this.subtitle});

  final String title, subtitle;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        title,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppColors.ink,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          height: 1.2,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        subtitle,
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted, fontSize: 14),
      ),
    ],
  );
}
