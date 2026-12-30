import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';

/// Latar belakang Kue Lapis Modern Aurora untuk mode terang & gelap TAKARKUY:
/// sangat lembut (#FFF1F7 jambu + #EBF8F1 mint di atas kanvas #FAFBF9 di mode terang,
/// serta velvet rose-emerald di atas #0E1512 di mode gelap) tanpa `BackdropFilter`.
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
                    // Glow kanan atas: soft mint (terang) / velvety emerald (gelap).
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.95, -0.88),
                          radius: 1.05,
                          colors: [
                            AppColors.auroraTopRight.withValues(
                              alpha: isDark ? 0.55 : 0.62,
                            ),
                            AppColors.auroraTopRight.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 1.0],
                        ),
                      ),
                    ),
                    // Glow kiri atas: soft jambu pink (terang) / calibrated dark rose (gelap).
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(-0.92, -0.78),
                          radius: 0.96,
                          colors: [
                            AppColors.auroraTopLeft.withValues(
                              alpha: isDark ? 0.48 : 0.78,
                            ),
                            AppColors.auroraTopLeft.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 1.0],
                        ),
                      ),
                    ),
                    // Glow bawah tengah: soft mint tenang.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.15, 0.80),
                          radius: 1.05,
                          colors: [
                            AppColors.auroraBottom.withValues(
                              alpha: isDark ? 0.50 : 0.65,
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
