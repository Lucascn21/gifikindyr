import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';

/// Material 3 Expressive wavy linear progress indicator (zero external deps).
///
/// Follows M3E / Jetpack Compose geometry & motion specs:
/// - `wavelength = 20.0`, `gap = 4.0`, `strokeWidth = 4.0`
/// - Amplitude decay to `0.0` at `<= 10%` and `>= 95%` progress
/// - Two staggered segments in indeterminate mode (`1750 ms` cycle)
class M3EWavyProgressBar extends StatefulWidget {
  const M3EWavyProgressBar({
    this.value,
    this.color = AppTokens.accent,
    this.trackColor = AppTokens.border,
    this.strokeWidth = 4.0,
    this.amplitude = 3.0,
    this.wavelength = 20.0,
    this.gap = 4.0,
    super.key,
  });

  /// Determinate progress in `[0.0, 1.0]`, or `null` for indeterminate motion.
  final double? value;
  final Color color;
  final Color trackColor;
  final double strokeWidth;
  final double amplitude;
  final double wavelength;
  final double gap;

  @override
  State<M3EWavyProgressBar> createState() => _M3EWavyProgressBarState();
}

class _M3EWavyProgressBarState extends State<M3EWavyProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1750),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.disableAnimationsOf(context);
    if (disable) {
      if (_controller.isAnimating) _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = (widget.amplitude * 2) + widget.strokeWidth + 4;
    final pct = widget.value?.clamp(0.0, 1.0);
    final semanticVal = pct == null
        ? 'In progress'
        : '${(pct * 100).round()} percent';
    return Semantics(
      label: 'Progress',
      value: semanticVal,
      child: RepaintBoundary(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _WavyProgressPainter(
                  phase: _controller.value * math.pi * 2,
                  sweepT: _controller.value,
                  value: pct,
                  color: widget.color,
                  trackColor: widget.trackColor,
                  strokeWidth: widget.strokeWidth,
                  amplitude: widget.amplitude,
                  wavelength: widget.wavelength,
                  gap: widget.gap,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

final class _WavyProgressPainter extends CustomPainter {
  const _WavyProgressPainter({
    required this.phase,
    required this.sweepT,
    required this.value,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
    required this.amplitude,
    required this.wavelength,
    required this.gap,
  });

  static const Curve _lineEasing = Cubic(0.2, 0.0, 0.0, 1.0);

  final double phase;
  final double sweepT;
  final double? value;
  final Color color;
  final Color trackColor;
  final double strokeWidth;
  final double amplitude;
  final double wavelength;
  final double gap;

  double _evaluateSegment({
    required double delayMs,
    required double durationMs,
  }) {
    const totalMs = 1750.0;
    final start = delayMs / totalMs;
    final end = (delayMs + durationMs) / totalMs;
    if (sweepT < start) return 0.0;
    if (sweepT > end) return 1.0;
    return _lineEasing.transform((sweepT - start) / (end - start));
  }

  /// Matches Jetpack Compose M3E amplitude decay near 0% and 100%.
  double _effectiveAmplitude(double? progress) {
    if (progress == null) return amplitude;
    if (progress <= 0.1 || progress >= 0.95) return 0.0;
    return amplitude;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final pad = strokeWidth / 2;
    final fullW = size.width - strokeWidth;
    if (fullW <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final wavePaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final amp = _effectiveAmplitude(value);

    if (value != null) {
      final activeEnd = pad + fullW * value!;
      final tailStart = activeEnd + gap + strokeWidth;
      if (tailStart < pad + fullW) {
        canvas.drawLine(
          Offset(tailStart, cy),
          Offset(pad + fullW, cy),
          trackPaint,
        );
      }
      _drawWave(canvas, pad, activeEnd, cy, amp, wavePaint);

      // End-stop indicator dot.
      if (value! < 0.99) {
        canvas.drawCircle(
          Offset(pad + fullW, cy),
          strokeWidth / 2,
          Paint()..color = color,
        );
      }
      return;
    }

    // Indeterminate mode: two staggered M3E segments.
    final seg1Head = _evaluateSegment(delayMs: 0, durationMs: 1000);
    final seg1Tail = _evaluateSegment(delayMs: 250, durationMs: 1000);
    final seg2Head = _evaluateSegment(delayMs: 650, durationMs: 850);
    final seg2Tail = _evaluateSegment(delayMs: 900, durationMs: 850);

    final segments = <(double, double)>[
      if (seg1Head - seg1Tail > 0.01)
        (pad + fullW * seg1Tail, pad + fullW * seg1Head),
      if (seg2Head - seg2Tail > 0.01)
        (pad + fullW * seg2Tail, pad + fullW * seg2Head),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    // Draw inactive track outside active segments with gap clearance.
    var cursor = pad;
    for (final seg in segments) {
      final trackEnd = seg.$1 - gap - strokeWidth / 2;
      if (trackEnd > cursor) {
        canvas.drawLine(Offset(cursor, cy), Offset(trackEnd, cy), trackPaint);
      }
      cursor = seg.$2 + gap + strokeWidth / 2;
    }
    if (cursor < pad + fullW) {
      canvas.drawLine(Offset(cursor, cy), Offset(pad + fullW, cy), trackPaint);
    }

    for (final seg in segments) {
      _drawWave(canvas, seg.$1, seg.$2, cy, amp, wavePaint);
    }
  }

  void _drawWave(
    Canvas canvas,
    double startX,
    double endX,
    double cy,
    double amp,
    Paint paint,
  ) {
    if (endX - startX <= 1.0) return;
    if (amp <= 0.01) {
      canvas.drawLine(Offset(startX, cy), Offset(endX, cy), paint);
      return;
    }
    final path = Path();
    final steps = math.max(12, ((endX - startX) / 2.0).ceil());
    for (var i = 0; i <= steps; i++) {
      final x = startX + (endX - startX) * (i / steps);
      final y = cy + math.sin((x / wavelength) * math.pi * 2 - phase) * amp;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WavyProgressPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.sweepT != sweepT ||
        oldDelegate.value != value ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.amplitude != amplitude ||
        oldDelegate.wavelength != wavelength ||
        oldDelegate.gap != gap;
  }
}
