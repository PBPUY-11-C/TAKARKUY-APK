import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

/// Mengekstrak rekomendasi durasi menit (1–240) dari kalimat langkah memasak
/// (mis. `"Masak selama 20 menit"` -> `20`, `"1-2 menit"` -> `2`).
int? extractMinutesFromStep(String stepText) {
  final match = RegExp(
    r'(\d{1,3})(?:\s*[-–]\s*(\d{1,3}))?\s*(?:menit|mnt)\b',
    caseSensitive: false,
  ).firstMatch(stepText);
  if (match == null) return null;
  final raw = match.group(2) ?? match.group(1);
  final parsed = int.tryParse(raw ?? '');
  if (parsed == null || parsed < 1 || parsed > 240) return null;
  return parsed;
}

/// Widget timer dapur interaktif dengan cincin progres melingkar (`CustomPaint`),
/// deteksi otomatis menit dari langkah, preset cepat, dan durasi kustom 1–240 menit.
class CookingTimerRing extends StatefulWidget {
  const CookingTimerRing({
    super.key,
    required this.stepIndex,
    this.suggestedMinutes,
  });

  final int stepIndex;
  final int? suggestedMinutes;

  @override
  State<CookingTimerRing> createState() => _CookingTimerRingState();
}

class _CookingTimerRingState extends State<CookingTimerRing> {
  static const _presets = [1, 3, 5, 10, 15, 20];

  Timer? _timer;
  late int _configuredMinutes = widget.suggestedMinutes ?? 5;
  late int _remainingSeconds = _configuredMinutes * 60;
  bool _running = false;

  @override
  void didUpdateWidget(covariant CookingTimerRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stepIndex != widget.stepIndex ||
        oldWidget.suggestedMinutes != widget.suggestedMinutes) {
      _stopTimer();
      _configuredMinutes = widget.suggestedMinutes ?? 5;
      _remainingSeconds = _configuredMinutes * 60;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    _running = false;
  }

  void _setMinutes(int minutes) {
    if (minutes < 1 || minutes > 240) return;
    setState(() {
      _stopTimer();
      _configuredMinutes = minutes;
      _remainingSeconds = minutes * 60;
    });
  }

  void _toggleStartPause() {
    if (_running) {
      setState(_stopTimer);
      return;
    }
    if (_remainingSeconds <= 0) {
      _remainingSeconds = _configuredMinutes * 60;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        setState(() {
          _remainingSeconds = 0;
          _stopTimer();
        });
      } else {
        setState(() => _remainingSeconds -= 1);
      }
    });
  }

  void _reset() {
    setState(() {
      _stopTimer();
      _remainingSeconds = _configuredMinutes * 60;
    });
  }

  Future<void> _openCustomMinutesDialog() async {
    final controller = TextEditingController(text: '$_configuredMinutes');
    String? errorText;
    final picked = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Atur Durasi Timer'),
              content: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Durasi (1–240 menit)',
                  errorText: errorText,
                  suffixText: 'menit',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final val = int.tryParse(controller.text.trim());
                    if (val == null || val < 1 || val > 240) {
                      setDialogState(() {
                        errorText = 'Masukkan angka bulat 1 sampai 240.';
                      });
                      return;
                    }
                    Navigator.pop(dialogContext, val);
                  },
                  child: const Text('Pakai'),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
    if (picked != null && mounted) _setMinutes(picked);
  }

  String get _formattedTime {
    final mm = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final ss = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  String get _statusLabel {
    if (_running) return 'Timer berjalan';
    if (_remainingSeconds == 0) return 'Waktu selesai!';
    if (_remainingSeconds < _configuredMinutes * 60) return 'Timer dijeda';
    return 'Siap dimulai';
  }

  @override
  Widget build(BuildContext context) {
    final totalSeconds = (_configuredMinutes * 60).clamp(1, 240 * 60);
    final progress = (_remainingSeconds / totalSeconds).clamp(0.0, 1.0);
    final isFinished = _remainingSeconds == 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isFinished ? AppColors.lime : AppColors.border,
          width: isFinished ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          if (widget.suggestedMinutes != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.auto_awesome_outlined,
                    size: 14,
                    color: AppColors.green,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Terdeteksi ${widget.suggestedMinutes} menit dari langkah ini',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox.square(
            dimension: 144,
            child: CustomPaint(
              painter: _TimerRingPainter(
                progress: progress,
                color: isFinished
                    ? AppColors.warn
                    : (_running ? AppColors.green : AppColors.greenMid),
                trackColor: AppColors.soft,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formattedTime,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _statusLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isFinished ? AppColors.warn : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (final preset in _presets)
                ChoiceChip(
                  label: Text('$preset mnt'),
                  selected: _configuredMinutes == preset,
                  selectedColor: AppColors.green,
                  backgroundColor: AppColors.canvas,
                  visualDensity: VisualDensity.compact,
                  side: BorderSide(
                    color: _configuredMinutes == preset
                        ? AppColors.green
                        : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _configuredMinutes == preset
                        ? Colors.white
                        : AppColors.ink,
                  ),
                  onSelected: (_) => _setMinutes(preset),
                ),
              ActionChip(
                label: const Text('Kustom'),
                avatar: const Icon(
                  Icons.edit_outlined,
                  size: 14,
                  color: AppColors.green,
                ),
                backgroundColor: AppColors.soft,
                visualDensity: VisualDensity.compact,
                onPressed: _openCustomMinutesDialog,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: _reset,
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text(
                    'Atur Ulang',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: _toggleStartPause,
                  icon: Icon(
                    _running
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 20,
                  ),
                  label: Text(
                    _running ? 'Jeda Timer' : 'Mulai Timer',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  const _TimerRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - stroke) / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = trackColor);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_TimerRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}
