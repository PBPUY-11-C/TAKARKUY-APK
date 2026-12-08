import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/router/app_navigation.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/core/widgets/brand_avatar.dart';

/// Halaman awal tamu (`/`): editorial welcome dengan ilustrasi bahan segar
/// yang memudar halus ke gradien latar dan satu ajakan masuk.
/// Pengguna yang sudah login tidak pernah melihat halaman ini (router mengalihkan ke Dashboard).
class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  static const headline = 'Takar budget,\nmasak hemat\ntanpa sisa.';

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Hormati pengaturan "kurangi gerakan": langsung tampil tanpa animasi.
    if (MediaQuery.of(context).disableAnimations) {
      _intro.value = 1;
    } else if (!_intro.isAnimating && _intro.value == 0) {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  /// Muncul bertahap: memudar sambil sedikit naik pada rentang [start, end] dari animasi awal.
  Widget _reveal(
    double start,
    double end,
    Widget child, {
    double slideY = 0.08,
  }) {
    final curved = CurvedAnimation(
      parent: _intro,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: Offset(0, slideY), end: Offset.zero).animate(
          curved,
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenSize = MediaQuery.sizeOf(context);
    final screenHeight = screenSize.height;
    final contentWidth = screenSize.width.clamp(320.0, 460.0);
    final headlineSize = math
        .min(contentWidth * 0.105, screenHeight * 0.052)
        .clamp(26.0, 42.0);
    final produceHeight = (screenHeight * 0.39).clamp(155.0, 390.0);
    final topGap = (screenHeight * 0.032).clamp(10.0, 34.0);
    final midGap = (screenHeight * 0.068).clamp(16.0, 68.0);

    final bgColors = isDark
        ? const [Color(0xFF163325), Color(0xFF0B1511)]
        : const [Color(0xFFE4FF65), Color(0xFFAEE841)];
    final headlineColor = isDark ? const Color(0xFFEDF5F0) : AppColors.ink;
    final ctaBg = isDark ? const Color(0xFFD4F45A) : AppColors.green;
    final ctaFg = isDark ? const Color(0xFF0F3D2E) : Colors.white;
    final contourColor = isDark
        ? const Color(0xFFD4F45A).withValues(alpha: 0.16)
        : const Color(0xFF0F3D2E).withValues(alpha: 0.14);

    final dotDrop = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.0, 0.22, curve: Curves.bounceOut),
    );
    final bgExpand = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.22, 0.46, curve: Curves.easeInOutCubic),
    );
    final logoFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.40, 0.56, curve: Curves.easeOut),
    );
    final logoSlideUp = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.60, 0.82, curve: Curves.easeInOutCubic),
    );
    final logoStartOffsetY = (screenHeight * 0.28).clamp(110.0, 240.0);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B1511) : Colors.white,
      body: AnimatedBuilder(
        animation: _intro,
        builder: (context, child) {
          final radiusFactor = bgExpand.value;
          if (radiusFactor >= 0.999) {
            return child!;
          }
          return ClipPath(
            clipper: _SplashCircleClipper(
              dropProgress: dotDrop.value,
              expandProgress: radiusFactor,
            ),
            child: child,
          );
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: bgColors,
            ),
          ),
          child: CustomPaint(
            painter: _ContourPainter(color: contourColor),
            child: SafeArea(
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 460),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(height: topGap),
                                AnimatedBuilder(
                                  animation: _intro,
                                  builder: (context, child) => Opacity(
                                    opacity: logoFade.value,
                                    child: Transform.translate(
                                      offset: Offset(
                                        0,
                                        (1 - logoSlideUp.value) *
                                            logoStartOffsetY,
                                      ),
                                      child: Transform.scale(
                                        scale: 0.88 + (0.12 * logoFade.value),
                                        child: child,
                                      ),
                                    ),
                                  ),
                                  child: _BrandMark(isDark: isDark),
                                ),
                                SizedBox(height: midGap),
                                _reveal(
                                  0.64,
                                  0.88,
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    child: Text(
                                      MenuPage.headline,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineLarge
                                          ?.copyWith(
                                            fontSize: headlineSize,
                                            height: 1.12,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.85,
                                            color: headlineColor,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _reveal(
                                  0.72,
                                  0.94,
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.pill,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: isDark ? 0.28 : 0.18,
                                              ),
                                              blurRadius: 22,
                                              offset: const Offset(0, 10),
                                            ),
                                          ],
                                        ),
                                        child: FilledButton(
                                          onPressed: () => openRoute(
                                            context,
                                            AppRoutes.login,
                                          ),
                                          style: FilledButton.styleFrom(
                                            backgroundColor: ctaBg,
                                            foregroundColor: ctaFg,
                                            minimumSize: const Size(0, 52),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 30,
                                            ),
                                            elevation: 0,
                                            textStyle: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          child: const Text('Mulai Sekarang'),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _reveal(
                          0.76,
                          1,
                          _ProduceHeroBackdrop(height: produceHeight),
                          slideY: 0.28,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo bersih tanpa kotak latar, diapit tagline kecil di atasnya.
class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final accentColor = isDark ? const Color(0xFFD4F45A) : AppColors.green;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'ATUR BUDGET & RESEP, KUY!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
              color: accentColor,
            ),
          ),
        ),
        const SizedBox(height: 10),
        BrandLogo(height: 80, light: isDark),
      ],
    );
  }
}

/// Foto bahan segar edge-to-edge di paruh bawah dengan ShaderMask grocery-fade.
class _ProduceHeroBackdrop extends StatelessWidget {
  const _ProduceHeroBackdrop({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Color(0xD9000000),
              Colors.black,
              Colors.black,
            ],
            stops: [0.0, 0.14, 0.28, 1.0],
          ).createShader(bounds),
          child: Image.asset(
            'assets/images/landing_produce.png',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
        ),
      ),
    );
  }
}

/// Garis kontur topografi tipis dan lingkaran aksen di atas gradien latar.
class _ContourPainter extends CustomPainter {
  const _ContourPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = color;

    const lines = 7;
    for (var i = 0; i < lines; i++) {
      final baseY = size.height * (0.09 + i * 0.055);
      final path = Path()..moveTo(-24, baseY);
      for (double x = -24; x <= size.width + 24; x += 10) {
        final t = x / size.width * 2 * math.pi;
        path.lineTo(
          x,
          baseY + math.sin(t + i * 0.65) * 14 + math.cos(t * 1.8 + i) * 5,
        );
      }
      canvas.drawPath(path, wavePaint);
    }

    final circlePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = color;
    final topRight = Offset(size.width * 0.85, size.height * 0.13);
    for (final r in [82.0, 112.0, 142.0]) {
      canvas.drawCircle(topRight, r, circlePaint);
    }
    final midLeft = Offset(size.width * 0.13, size.height * 0.42);
    for (final r in [88.0, 120.0]) {
      canvas.drawCircle(midLeft, r, circlePaint);
    }
  }

  @override
  bool shouldRepaint(_ContourPainter oldDelegate) => oldDelegate.color != color;
}

/// Klip lingkaran dari titik yang jatuh dari atas ke tengah layar, lalu mengembang penuh.
class _SplashCircleClipper extends CustomClipper<Path> {
  const _SplashCircleClipper({
    required this.dropProgress,
    required this.expandProgress,
  });

  final double dropProgress;
  final double expandProgress;

  @override
  Path getClip(Size size) {
    final startY = -32.0;
    final targetY = size.height / 2;
    final centerY = startY + (targetY - startY) * dropProgress;
    final center = Offset(size.width / 2, centerY);
    final maxRadius =
        math.sqrt(size.width * size.width + size.height * size.height) * 0.55;
    const baseDot = 22.0;
    final radius = baseDot + (maxRadius - baseDot) * expandProgress;
    return Path()..addOval(Rect.fromCircle(center: center, radius: radius));
  }

  @override
  bool shouldReclip(_SplashCircleClipper oldClipper) =>
      oldClipper.dropProgress != dropProgress ||
      oldClipper.expandProgress != expandProgress;
}
