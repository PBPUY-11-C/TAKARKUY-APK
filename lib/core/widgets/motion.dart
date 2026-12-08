import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';

/// Primitif animasi bersama. Semua menghormati "kurangi gerakan"
/// (`MediaQuery.disableAnimations`) dengan langsung tampil di keadaan akhir.
abstract final class TakarMotion {
  static const curve = Curves.easeOutCubic;
  static const press = Duration(milliseconds: 110);
  static const switcher = Duration(milliseconds: 220);
  static const entrance = Duration(milliseconds: 320);

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Durasi efektif: nol saat pengguna meminta gerakan dikurangi.
  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}

/// Efek tekan membal halus + getar ringan. `onTap == null` berarti tidak bisa diketuk.
class TakarTapScale extends StatefulWidget {
  const TakarTapScale({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = 0.97,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  @override
  State<TakarTapScale> createState() => _TakarTapScaleState();
}

class _TakarTapScaleState extends State<TakarTapScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  void _handleTap() {
    if (widget.haptic) HapticFeedback.selectionClick();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    // Listener (bukan gesture) agar status tekan tidak berebut dengan scroll/tombol di dalamnya.
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration: TakarMotion.of(context, TakarMotion.press),
        curve: TakarMotion.curve,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _handleTap,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Masuk bertahap (memudar + naik) untuk 6 item pertama daftar; item ke-7+ langsung tampil.
class StaggeredFadeSlide extends StatefulWidget {
  const StaggeredFadeSlide({
    super.key,
    required this.index,
    required this.child,
    this.delayMs = 45,
    this.offsetY = 16,
  });

  static const animatedItems = 6;

  final int index;
  final Widget child;
  final int delayMs;
  final double offsetY;

  @override
  State<StaggeredFadeSlide> createState() => _StaggeredFadeSlideState();
}

class _StaggeredFadeSlideState extends State<StaggeredFadeSlide>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  late Animation<double> _progress;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    if (widget.index >= StaggeredFadeSlide.animatedItems ||
        TakarMotion.reduced(context)) {
      return;
    }
    // Jeda dihitung di dalam satu controller (Interval), tanpa Timer yang tertinggal di tes.
    final delay = widget.index * widget.delayMs;
    final total = TakarMotion.entrance.inMilliseconds + delay;
    final controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    );
    _progress = CurvedAnimation(
      parent: controller,
      curve: Interval(delay / total, 1, curve: TakarMotion.curve),
    );
    _controller = controller..forward();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null) return widget.child;
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _progress.value,
        child: Transform.translate(
          offset: Offset(0, widget.offsetY * (1 - _progress.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Pergantian konten tab/filter yang halus. Beri `child` sebuah `key` unik per isi.
class TakarAnimatedSwitcher extends StatelessWidget {
  const TakarAnimatedSwitcher({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: TakarMotion.of(context, TakarMotion.switcher),
      switchInCurve: TakarMotion.curve,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Denyut lembut untuk kerangka loading. Berhenti sendiri setelah beberapa siklus
/// (tidak pernah repeat tanpa batas) dan statis saat gerakan dikurangi.
class TakarShimmer extends StatefulWidget {
  const TakarShimmer({super.key, required this.child});

  static const cycles = 6;

  final Widget child;

  @override
  State<TakarShimmer> createState() => _TakarShimmerState();
}

class _TakarShimmerState extends State<TakarShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TakarMotion.reduced(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.repeat(reverse: true, count: TakarShimmer.cycles * 2);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween(begin: 1.0, end: 0.55).animate(_controller),
    child: widget.child,
  );
}

/// Kartu kerangka (judul + dua baris) pengganti spinner saat memuat pertama kali.
class TakarSkeletonCard extends StatelessWidget {
  const TakarSkeletonCard({super.key, this.height = 92});

  final double height;

  @override
  Widget build(BuildContext context) {
    Widget bar(double widthFactor, double barHeight) => FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: barHeight,
        decoration: BoxDecoration(
          color: AppColors.soft,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    );

    return Container(
      height: height,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(AppRadius.inset),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(0.7, 14),
                const SizedBox(height: 10),
                bar(0.45, 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Goyang horizontal singkat (240 ms) + haptic saat validasi gagal.
/// Naikkan [shakeCount] untuk memicu goyangan baru.
class TakarShake extends StatefulWidget {
  const TakarShake({
    super.key,
    required this.shakeCount,
    required this.child,
  });

  final int shakeCount;
  final Widget child;

  @override
  State<TakarShake> createState() => _TakarShakeState();
}

class _TakarShakeState extends State<TakarShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );
  late final Animation<double> _offset = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: -6), weight: 1),
    TweenSequenceItem(tween: Tween(begin: -6, end: 6), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 6, end: -4), weight: 2),
    TweenSequenceItem(tween: Tween(begin: -4, end: 4), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 4, end: 0), weight: 1),
  ]).animate(_controller);

  @override
  void didUpdateWidget(covariant TakarShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shakeCount > oldWidget.shakeCount) {
      HapticFeedback.mediumImpact();
      if (!TakarMotion.reduced(context)) {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offset,
      builder: (_, child) =>
          Transform.translate(offset: Offset(_offset.value, 0), child: child),
      child: widget.child,
    );
  }
}
