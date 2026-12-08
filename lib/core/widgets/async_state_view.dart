import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';

/// Tampilan standar data dari API, urutannya: gagal, memuat, kosong, lalu isi.
/// Saat memuat ulang (`loading` dan `hasData`), isi lama tetap tampil dengan garis progres di atas.
class AsyncStateView extends StatelessWidget {
  const AsyncStateView({
    super.key,
    required this.builder,
    this.loading = false,
    this.hasData = false,
    this.error,
    this.onRetry,
    this.empty = false,
    this.emptyMessage = 'Belum ada data.',
  });

  final WidgetBuilder builder;
  final bool loading;
  final bool hasData;
  final String? error;
  final VoidCallback? onRetry;
  final bool empty;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return _Message(
        icon: Icons.cloud_off_outlined,
        message: error!,
        action: onRetry == null
            ? null
            : OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
      );
    }
    if (loading && !hasData) {
      return Semantics(
        label: 'Memuat…',
        liveRegion: true,
        child: ExcludeSemantics(
          child: TakarShimmer(
            child: ListView.separated(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: 3,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, _) => const TakarSkeletonCard(),
            ),
          ),
        ),
      );
    }
    if (empty) {
      return _Message(icon: Icons.inbox_outlined, message: emptyMessage);
    }
    return Column(
      children: [
        if (loading) const LinearProgressIndicator(minHeight: 2),
        Expanded(child: Builder(builder: builder)),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.8, end: 1.0),
              duration: TakarMotion.of(context, const Duration(milliseconds: 260)),
              curve: Curves.easeOutBack,
              builder: (_, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Icon(icon, size: 40, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.ink),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
