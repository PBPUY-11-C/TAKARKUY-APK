import 'package:flutter/material.dart';

import 'auth_theme.dart';
import 'signup_validation.dart';

class PasswordRequirements extends StatelessWidget {
  const PasswordRequirements({
    super.key,
    required this.password,
    required this.confirmation,
  });

  final String password;
  final String confirmation;

  @override
  Widget build(BuildContext context) {
    final colors = AuthColors(Theme.of(context).brightness);
    final requirements = {
      'Min 8': password.length >= 8,
      'Kapital': SignupValidation.hasUppercase(password),
      'Angka': SignupValidation.hasNumber(password),
      'Simbol': SignupValidation.hasSymbol(password),
      'Cocok': confirmation.isNotEmpty && confirmation == password,
    };
    return Wrap(
      spacing: 14,
      runSpacing: 10,
      children: [
        for (final MapEntry(key: label, value: satisfied)
            in requirements.entries)
          Semantics(
            label: '$label: ${satisfied ? 'terpenuhi' : 'belum terpenuhi'}',
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  satisfied
                      ? Icons.check_circle_outline
                      : Icons.radio_button_unchecked,
                  size: 13,
                  color: satisfied ? colors.accent : colors.muted,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: colors.muted),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
