import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';

/// Toast mengambang bergaya Kue Lapis Modern (sukses / error / info):
/// selalu duduk rapi di atas floating bottom navigation bar (margin bawah 92dp)
/// agar tidak pernah menimpa tab navigasi.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool error = false,
  bool success = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  const bottomMargin = 86.0;

  final _ToastType type = error
      ? _ToastType.error
      : success
      ? _ToastType.success
      : _ToastType.info;

  if (type == _ToastType.success) {
    HapticFeedback.lightImpact();
  } else if (type == _ToastType.error) {
    HapticFeedback.mediumImpact();
  }

  final bg = switch (type) {
    _ToastType.success => AppColors.green,
    _ToastType.error => AppColors.danger,
    _ToastType.info => AppColors.ink,
  };
  final fg = switch (type) {
    _ToastType.success => AppColors.onGreen,
    _ToastType.error => Colors.white,
    _ToastType.info => AppColors.surface,
  };
  final actionColor = switch (type) {
    _ToastType.success => AppColors.isDark ? AppColors.onGreen : AppColors.yellow,
    _ToastType.error => Colors.white,
    _ToastType.info => AppColors.yellow,
  };
  final borderColor = switch (type) {
    _ToastType.success => AppColors.yellow.withValues(alpha: 0.35),
    _ToastType.error => Colors.white.withValues(alpha: 0.2),
    _ToastType.info => AppColors.surface.withValues(alpha: 0.16),
  };

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 6,
        duration: Duration(seconds: actionLabel == null ? 2 : 4),
        // Bawaan Flutter: toast bertombol tidak pernah hilang, padahal "Urungkan" hanya berlaku 4 detik.
        persist: false,
        backgroundColor: bg,
        margin: const EdgeInsets.fromLTRB(18, 0, 18, bottomMargin),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor),
        ),
        content: Row(
          children: [
            _AnimatedToastIcon(type: type, fg: fg),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: fg,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        action: actionLabel == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                textColor: actionColor,
                onPressed: onAction ?? () {},
              ),
      ),
    );
}

enum _ToastType { success, error, info }

class _AnimatedToastIcon extends StatelessWidget {
  const _AnimatedToastIcon({required this.type, required this.fg});

  final _ToastType type;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return switch (type) {
      _ToastType.success => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.6, end: 1.0),
        duration: TakarMotion.of(context, const Duration(milliseconds: 250)),
        curve: Curves.easeOutBack,
        builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
        child: Icon(
          Icons.check_circle_rounded,
          size: 20,
          color: AppColors.isDark ? fg : AppColors.yellow,
        ),
      ),
      _ToastType.error => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: TakarMotion.of(context, const Duration(milliseconds: 240)),
        builder: (_, t, child) {
          final dx = t >= 1.0 ? 0.0 : math.sin(t * math.pi * 6) * 4.0 * (1 - t);
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: const Icon(Icons.error_outline_rounded, size: 20, color: Colors.white),
      ),
      _ToastType.info => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: TakarMotion.of(context, const Duration(milliseconds: 150)),
        builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
        child: Icon(Icons.info_outline_rounded, size: 20, color: fg),
      ),
    };
  }
}
