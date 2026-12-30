import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';

/// Toast mengambang bergaya TAKARKUY dengan 3 tipe (sukses / error / info):
/// pesan singkat tampil di tengah layar; toast dengan tombol aksi ("Urungkan")
/// tetap mengambang rapi di dekat jangkauan ibu jari.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool error = false,
  bool success = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final size = MediaQuery.maybeSizeOf(context);
  final height = size?.height ?? 720;
  final bottomMargin = actionLabel == null
      ? (height * 0.42).clamp(120.0, 380.0)
      : 20.0;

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
    _ToastType.success => AppColors.surface,
    _ToastType.error => Colors.white,
    _ToastType.info => AppColors.surface,
  };
  final borderColor = switch (type) {
    _ToastType.success => AppColors.lime.withValues(alpha: 0.35),
    _ToastType.error => Colors.white.withValues(alpha: 0.16),
    _ToastType.info => AppColors.surface.withValues(alpha: 0.14),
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
        margin: EdgeInsets.fromLTRB(24, 0, 24, bottomMargin),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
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
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        action: actionLabel == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                textColor: AppColors.lime,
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
        child: Icon(Icons.check_circle_rounded, size: 20, color: AppColors.lime),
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
