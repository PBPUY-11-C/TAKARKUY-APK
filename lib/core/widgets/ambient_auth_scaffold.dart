import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';

/// Kerangka layar login/daftar: header visual bahan segar lembut di puncak yang
/// memudar mulus ke kanvas permukaan di belakang judul formulir.
class AmbientAuthScaffold extends StatelessWidget {
  const AmbientAuthScaffold({
    super.key,
    required this.body,
    this.showBackButton = false,
    this.onBack,
    this.headerHeightFactor = 0.24,
  });

  final Widget body;
  final bool showBackButton;
  final VoidCallback? onBack;

  /// Proporsi tinggi header bahan segar terhadap tinggi layar (default 24%).
  final double headerHeightFactor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 80;
    final headerHeight = keyboardOpen
        ? 96.0
        : (size.height * headerHeightFactor).clamp(112.0, 224.0);
    final surface = AppColors.surface;

    return Scaffold(
      backgroundColor: surface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Header visual bahan segar yang memudar mulus ke permukaan layar auth.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: headerHeight,
            child: ExcludeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: isDark ? 0.42 : 0.68,
                    child: Image.asset(
                      'assets/images/landing_produce.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          isDark
                              ? const Color(0x66163325)
                              : const Color(0x4DD4F45A),
                          surface.withValues(alpha: isDark ? 0.72 : 0.56),
                          surface,
                        ],
                        stops: const [0.0, 0.62, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Cahaya ambient lime-mint halus di sisi atas.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -1.1),
                radius: 1.05,
                colors: isDark
                    ? const [
                        Color(0x28D4F45A),
                        Color(0x181B3529),
                        Color(0x0015231C),
                      ]
                    : const [
                        Color(0x40D4F45A),
                        Color(0x20E6F5EC),
                        Color(0x00FFFFFF),
                      ],
                stops: const [0, 0.45, 1],
              ),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showBackButton)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12, top: 8),
                        child: Material(
                          color: surface.withValues(alpha: 0.88),
                          shape: CircleBorder(
                            side: BorderSide(color: AppColors.border),
                          ),
                          child: IconButton(
                            tooltip: 'Kembali',
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            icon: const Icon(Icons.arrow_back_rounded),
                            color: AppColors.ink,
                            onPressed:
                                onBack ?? () => Navigator.maybePop(context),
                          ),
                        ),
                      ),
                    ),
                  Expanded(child: body),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
