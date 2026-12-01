import 'package:flutter/material.dart';

import 'auth_theme.dart';
import 'signup_validation.dart';

class PasswordRequirements extends StatelessWidget {
  const PasswordRequirements({
    super.key,
    required this.password,
    this.confirmation,
    this.asChips = false,
  });

  final String password;
  final String? confirmation;
  final bool asChips;

  @override
  Widget build(BuildContext context) {
    final requirements = {
      'Min 8': password.length >= 8,
      'Kapital': SignupValidation.hasUppercase(password),
      'Angka': SignupValidation.hasNumber(password),
      'Simbol': SignupValidation.hasSymbol(password),
      if (confirmation != null)
        'Cocok': SignupValidation.confirmation(confirmation, password) == null,
    };
    return Wrap(
      spacing: asChips ? 6 : 14,
      runSpacing: asChips ? 6 : 10,
      children: [
        for (final MapEntry(key: label, value: satisfied)
            in requirements.entries)
          PasswordRequirement(
            label: label,
            satisfied: satisfied,
            asChip: asChips,
          ),
      ],
    );
  }
}

class PasswordRequirement extends StatelessWidget {
  const PasswordRequirement({
    super.key,
    required this.label,
    required this.satisfied,
    this.asChip = false,
  });

  final String label;
  final bool satisfied;
  final bool asChip;

  @override
  Widget build(BuildContext context) {
    final colors = AuthColors(Theme.of(context).brightness);
    final color = satisfied ? colors.accent : colors.muted;
    final indicator = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          satisfied ? Icons.check_circle_outline : Icons.radio_button_unchecked,
          size: 13,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: asChip ? color : colors.muted,
            fontWeight: asChip && satisfied ? FontWeight.w600 : null,
          ),
        ),
      ],
    );
    return Semantics(
      label: '$label: ${satisfied ? 'terpenuhi' : 'belum terpenuhi'}',
      excludeSemantics: true,
      child: asChip
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: colors.soft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                child: indicator,
              ),
            )
          : indicator,
    );
  }
}
