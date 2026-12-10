import 'dart:convert';

import '../../core/ai_safety.dart';
import '../../data/models/user_models.dart';
import 'json_parser.dart';

/// Parses and sanitises structured LLM output into a typed [AiPlan].
class AiResponseParser {
  const AiResponseParser();

  AiPlan parse({
    required String raw,
    required String uid,
    required String source,
    required String promptVersion,
    required DateTime now,
    required Set<int> allowedSurahNumbers,
    String id = '',
  }) {
    final json = parseJsonObject(raw);
    final summary = _safeText(json['summary'], fallback: 'Your adapted study plan', max: 240);
    final revisionTip = _safeText(json['revisionTip'], fallback: 'Review due verses before adding new ones.', max: 240);
    final focusMinutes = ((json['focusMinutes'] as num?)?.toInt() ?? 20).clamp(5, 180).toInt();

    final steps = (json['steps'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .take(6)
        .map((s) => s.length > 200 ? s.substring(0, 200) : s)
        .toList(growable: false);

    final references = <AiPlanReference>[];
    for (final entry in (json['verses'] as List<dynamic>? ?? const <dynamic>[]).take(4)) {
      if (entry is! Map<String, dynamic>) continue;
      final surah = (entry['surahNumber'] as num?)?.toInt() ?? 0;
      if (!allowedSurahNumbers.contains(surah)) continue;
      final start = (entry['startVerse'] as num?)?.toInt() ?? 1;
      final end = (entry['endVerse'] as num?)?.toInt() ?? start;
      final safeStart = start < 1 ? 1 : start;
      final safeEnd = end < safeStart ? safeStart : end;
      if (safeEnd - safeStart > 20) continue;
      references.add(AiPlanReference(
        surahNumber: surah,
        startVerse: safeStart,
        endVerse: safeEnd,
        reason: _safeText(entry['reason'], fallback: 'Suggested by your study plan', max: 160),
      ));
    }

    final quizRuleIds = (json['quizRuleIds'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && s.length <= 80)
        .take(3)
        .toList(growable: false);

    if (steps.isEmpty) {
      throw const FormatException('Plan must include at least one step.');
    }
    final combined = <String>[summary, revisionTip, ...steps, ...references.map((r) => r.reason)].join('\n');
    if (containsArabicScript(combined)) {
      throw const FormatException('Plan unexpectedly contains Arabic script; refusing to display generated scripture.');
    }

    return AiPlan(
      id: id.isEmpty ? '${uid}_${now.microsecondsSinceEpoch}' : id,
      uid: uid,
      generatedAt: now,
      source: source,
      promptVersion: promptVersion,
      summary: summary,
      focusMinutes: focusMinutes,
      steps: steps,
      verses: references,
      revisionTip: revisionTip,
      quizRuleIds: quizRuleIds,
    );
  }

  String _safeText(dynamic value, {required String fallback, required int max}) {
    if (value is! String) return fallback;
    final trimmed = value.trim();
    if (trimmed.isEmpty) return fallback;
    final bounded = trimmed.length > max ? trimmed.substring(0, max) : trimmed;
    try {
      jsonEncode(bounded);
    } catch (_) {
      return fallback;
    }
    return bounded;
  }
}
