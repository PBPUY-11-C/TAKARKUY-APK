import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';

/// Latar belakang Botanical Aurora Gradient untuk mode terang & gelap TAKARKUY.
/// Menggunakan 3 radial glow lembut di atas `AppColors.canvas` tanpa `BackdropFilter`
/// agar tetap 60fps, ringan, dan menjaga kontras WCAG AA di belakang kartu solid.
class TakarAuroraBackground extends StatelessWidget {
  const TakarAuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (context.findAncestorWidgetOfExactType<_AuroraScope>() != null) {
      return child;
    }
    final isDark = AppColors.isDark;
    return _AuroraScope(
      child: DecoratedBox(
        decoration: BoxDecoration(color: AppColors.canvas),
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Glow kanan atas: sage-mint (terang) / emerald dalam (gelap).
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.95, -0.88),
                          radius: 1.05,
                          colors: [
                            AppColors.auroraTopRight.withValues(
                              alpha: isDark ? 0.65 : 0.72,
                            ),
                            AppColors.auroraTopRight.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 1.0],
                        ),
                      ),
                    ),
                    // Glow kiri atas: lime-cream hangat (terang) / moss-lime redup (gelap).
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(-0.92, -0.78),
                          radius: 0.92,
                          colors: [
                            AppColors.auroraTopLeft.withValues(
                              alpha: isDark ? 0.55 : 0.52,
                            ),
                            AppColors.auroraTopLeft.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 1.0],
                        ),
                      ),
                    ),
                    // Glow bawah tengah: pale botanical teal (terang) / deep pine teal (gelap).
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.15, 0.78),
                          radius: 1.05,
                          colors: [
                            AppColors.auroraBottom.withValues(
                              alpha: isDark ? 0.60 : 0.65,
                            ),
                            AppColors.auroraBottom.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 1.0],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _AuroraScope extends StatelessWidget {
  const _AuroraScope({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
