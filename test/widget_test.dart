import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_ai/core/theme/app_theme.dart';
import 'package:noor_ai/core/theme/waveform_painter.dart';

void main() {
  test('theme uses the Noor palette in both brightness modes', () {
    final night = buildTheme(Brightness.dark);
    final day = buildTheme(Brightness.light);

    expect(night.colorScheme.primary, NoorColors.cyan);
    expect(day.colorScheme.primary, NoorColors.cyan);
    expect(night.scaffoldBackgroundColor, NoorColors.slate900);
    expect(day.scaffoldBackgroundColor, NoorColors.sand);
    expect(night.colorScheme.surface, NoorColors.slate800);
    expect(day.navigationBarTheme.indicatorColor,
        NoorColors.cyan.withValues(alpha: 0.18));
  });

  test('waveform painter uses the configured accent and opacity', () {
    const painter = WaveformPainter(color: NoorColors.cyan, opacity: 0.16, phase: 1.2);
    expect(painter.color, NoorColors.cyan);
    expect(painter.opacity, 0.16);
    expect(painter.phase, 1.2);
  });
}
