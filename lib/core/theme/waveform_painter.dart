import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Subtle geometric waveform motif used behind contemplative screens.
class WaveformPainter extends CustomPainter {
  const WaveformPainter({required this.color, this.opacity = 0.18, this.phase = 0});

  final Color color;
  final double opacity;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (var line = 0; line < 5; line++) {
      final path = Path();
      final amplitude = 10 + line * 7.0;
      final baseline = size.height * (0.18 + line * 0.14);
      for (var x = 0.0; x <= size.width; x += 8) {
        final y = baseline +
            math.sin((x / 74) + phase + line * 0.55) * amplitude * 0.35 +
            math.sin((x / 29) + phase * 0.7) * (amplitude * 0.12);
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(WaveformPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.opacity != opacity || oldDelegate.phase != phase;
}

class WaveformBackground extends StatelessWidget {
  const WaveformBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: WaveformPainter(
                color: isDark ? NoorColors.cyan : NoorColors.walnut,
                opacity: isDark ? 0.10 : 0.07,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
