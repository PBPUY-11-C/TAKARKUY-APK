import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';

/// Modal konfirmasi "Hapus bahan" (muncul saat tombol "Hapus" di EditItemPage ditekan).
/// Mengembalikan `true` jika pengguna menekan "Ya, hapus bahan", atau `false`/null jika batal.
Future<bool?> showDeleteItemSheet(
  BuildContext context, {
  required String itemName,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    constraints: const BoxConstraints(maxWidth: 720),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Hapus bahan dari Pantry?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              itemName,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Bahan akan diarsipkan dari daftar stok aktif. Kamu masih bisa membatalkannya sebentar lewat tombol Batal.',
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(sheetContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: AppColors.surface,
              ),
              child: const Text(
                'Ya, hapus bahan',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(sheetContext, false),
              child: const Text(
                'Batal',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    },
  );
}
