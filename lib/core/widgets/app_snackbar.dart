import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';

/// Toast mengambang bergaya TAKARKUY: pesan singkat tampil di tengah layar dengan
/// warna selaras tema (hijau hutan / merah error); toast dengan tombol aksi ("Batal")
/// tetap mengambang rapi di dekat jangkauan ibu jari.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool error = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final size = MediaQuery.maybeSizeOf(context);
  final height = size?.height ?? 720;
  final bottomMargin = actionLabel == null
      ? (height * 0.42).clamp(120.0, 380.0)
      : 20.0;
  final bg = error ? AppColors.danger : AppColors.green;
  final fg = error ? Colors.white : AppColors.surface;
  final icon = error
      ? Icons.error_outline_rounded
      : Icons.check_circle_outline_rounded;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 6,
        duration: Duration(seconds: actionLabel == null ? 2 : 4),
        backgroundColor: bg,
        margin: EdgeInsets.fromLTRB(24, 0, 24, bottomMargin),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: error
                ? Colors.white.withValues(alpha: 0.16)
                : AppColors.lime.withValues(alpha: 0.35),
          ),
        ),
        content: Row(
          children: [
            Icon(icon, size: 18, color: error ? Colors.white : AppColors.lime),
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
