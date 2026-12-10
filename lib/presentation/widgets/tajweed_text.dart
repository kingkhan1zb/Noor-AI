import 'package:flutter/material.dart';

import '../../data/models/quran_models.dart';
import '../../domain/services/tajweed_annotation_parser.dart';

Color _colorFromHex(String hex, {Color fallback = Colors.transparent}) {
  final cleaned = hex.replaceFirst('#', '');
  if (cleaned.length != 6) return fallback;
  return Color(int.parse('FF$cleaned', radix: 16));
}

/// Renders verified `quran-tajweed` annotation markup as coloured Arabic spans.
class TajweedText extends StatelessWidget {
  const TajweedText({
    super.key,
    required this.annotatedText,
    required this.rules,
    this.fontSize = 30,
  });

  final String annotatedText;
  final List<TajweedRule> rules;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final segments = const TajweedAnnotationParser().parse(annotatedText, rules);
    final spans = segments.map((segment) {
      final color = _colorFromHex(segment.color, fallback: Colors.transparent);
      return TextSpan(
        text: segment.text,
        style: TextStyle(
          color: segment.ruleId.isEmpty ? null : color,
          backgroundColor: segment.ruleId.isEmpty || color == Colors.transparent
              ? null
              : color.withValues(alpha: 0.12),
          fontWeight: segment.ruleId.isEmpty ? FontWeight.normal : FontWeight.w700,
        ),
      );
    }).toList(growable: false);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: RichText(
        textAlign: TextAlign.right,
        text: TextSpan(
          style: TextStyle(
            fontSize: fontSize,
            height: 2.1,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          children: spans,
        ),
      ),
    );
  }
}
