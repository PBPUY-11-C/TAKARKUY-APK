import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/router/app_navigation.dart';
import 'package:takarkuy_apk/core/router/app_router.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/brand_avatar.dart';

/// Halaman awal tamu (`/`): splash + Get Started bergradien lime dengan satu ajakan masuk.
/// Pengguna yang sudah login tidak pernah melihat halaman ini (router mengalihkan ke Dashboard).
class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  static const headline = 'Takar budget,\nmasak hemat\ntanpa sisa.';

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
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
  Widget _reveal(double start, double end, Widget child) {
    final curved = CurvedAnimation(
      parent: _intro,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.lime, AppColors.limeEnd],
          ),
        ),
        child: CustomPaint(
          painter: const _ContourPainter(),
          child: SafeArea(
            bottom: false,
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 28),
                      _reveal(0, 0.5, const _BrandMark()),
                      const SizedBox(height: 36),
                      _reveal(
                        0.25,
                        0.75,
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Text(
                            MenuPage.headline,
                            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                              fontSize: 34,
                              height: 1.12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _reveal(
                        0.4,
                        0.9,
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FilledButton(
                              onPressed: () => openRoute(context, AppRoutes.login),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.green,
                                foregroundColor: AppColors.surface,
                                padding: const EdgeInsets.symmetric(horizontal: 28),
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              child: const Text('Mulai Sekarang →'),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Expanded(child: _reveal(0.5, 1, const _PantryComposition())),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo tanpa kotak latar, diapit tagline kecil di atasnya.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'TATA KELOLA ANGGARAN & RESEP',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 2.4,
            color: AppColors.green,
          ),
        ),
        const SizedBox(height: 14),
        // Logo bergaris gelap; di Mode Gelap pakai versi terang agar tetap terbaca.
        BrandLogo(
          height: 104,
          light: Theme.of(context).brightness == Brightness.dark,
        ),
      ],
    );
  }
}

/// Komposisi bahan dapur di bagian bawah: avatar bahan resmi bertumpuk di atas "meja" putih.
class _PantryComposition extends StatelessWidget {
  const _PantryComposition();

  // (avatar, posisi x relatif -1..1, naik dari meja, ukuran, kemiringan derajat)
  static const _items = [
    ('leaf', -0.78, 70.0, 72.0, -10.0),
    ('carrot', -0.36, 118.0, 92.0, -4.0),
    ('rice', 0.08, 86.0, 84.0, 6.0),
    ('tempe', 0.5, 128.0, 78.0, 10.0),
    ('chef', 0.84, 64.0, 70.0, 4.0),
  ];

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 230),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 120,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.55),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(48)),
                ),
              ),
            ),
            for (final (key, x, lift, size, tilt) in _items)
              Positioned.fill(
                child: Align(
                  alignment: Alignment(x, 1),
                  child: Padding(
                    padding: EdgeInsets.only(bottom: lift),
                    child: Transform.rotate(
                      angle: tilt * math.pi / 180,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(size / 4),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.green.withValues(alpha: 0.16),
                              blurRadius: 24,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: BrandAvatar(avatarKey: key, size: size),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Garis kontur bergelombang tipis di atas gradien lime.
class _ContourPainter extends CustomPainter {
  const _ContourPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.green.withValues(alpha: 0.08);
    const lines = 14;
    for (var i = 0; i < lines; i++) {
      final baseY = size.height * (i + 0.5) / lines;
      final path = Path()..moveTo(0, baseY);
      for (double x = 0; x <= size.width; x += 8) {
        final t = x / size.width * 2 * math.pi;
        path.lineTo(x, baseY + math.sin(t + i * 0.7) * 14 + math.sin(t * 2.3 + i) * 6);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_ContourPainter oldDelegate) => false;
}
