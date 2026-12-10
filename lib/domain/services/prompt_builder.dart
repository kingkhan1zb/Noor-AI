import 'dart:convert';

import '../../core/ai_safety.dart';
import '../../data/models/ai_models.dart';

class LlmMessage {
  const LlmMessage({required this.role, required this.content});

  final String role;
  final String content;

  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}

/// Versioned, bounded prompt templates.
///
/// The context contains progress metadata only — never Quranic text, tafsir or
/// translation. Templates explicitly forbid scripture generation and fatwas.
class PromptBuilder {
  static const version = 'noor-plan-v1';
  static const int defaultMaxTokens = 700;
  static const double defaultTemperature = 0.2;
  static const int maxRequestCharacters = 240;

  static const String _system = '''
You are Noor AI's study-planning assistant. $aiPromptDisclaimer
You may ONLY discuss: study plans, revision pacing, memorisation scheduling, and
plain-language descriptions of Tajweed rules.
Never write, translate, paraphrase, reconstruct, quote or embed Quranic verses or
Arabic Quran text. Never provide tafsir, religious rulings, legal advice or fatwas.
If asked for any of those, reply with a JSON object containing "summary" that
politely declines and redirects to a qualified scholar.
Return ONLY a JSON object. No Markdown, no commentary outside JSON.
''';

  static const String _planSchema = '''
Required JSON schema:
{
  "summary": "one short sentence about the study goal",
  "focusMinutes": 20,
  "steps": ["max 6 short study actions"],
  "verses": [{"surahNumber": 112, "startVerse": 1, "endVerse": 4, "reason": "why this range fits the plan"}],
  "revisionTip": "one short spacing tip",
  "quizRuleIds": ["rule id from the supplied context"]
}
Bounds: focusMinutes 5-180; at most 4 verse ranges; at most 6 steps; at most 3 quizRuleIds.
Use only surah numbers present in the supplied context. Do not invent progress data.
''';

  static List<LlmMessage> buildPlanMessages(StudyContext context) {
    final decision = checkStudyRequest(context.request);
    if (decision.blocked) {
      throw ArgumentError('Blocked study request: ${decision.reason}');
    }
    final safeContext = StudyContext(
      uid: context.uid,
      request: context.request.trim().length > maxRequestCharacters
          ? context.request.trim().substring(0, maxRequestCharacters)
          : context.request.trim(),
      memorizedVerseCount: context.memorizedVerseCount.clamp(0, 100000).toInt(),
      dueRevisionCount: context.dueRevisionCount.clamp(0, 100000).toInt(),
      streakDays: context.streakDays.clamp(0, 100000).toInt(),
      weakRuleIds: context.weakRuleIds.take(8).toList(),
      recentSurahNumbers: context.recentSurahNumbers.take(8).toList(),
      activePlanCount: context.activePlanCount.clamp(0, 1000).toInt(),
      availableMinutes: context.availableMinutes.clamp(5, 180).toInt(),
      generatedAt: context.generatedAt,
    );
    return <LlmMessage>[
      const LlmMessage(role: 'system', content: _system),
      LlmMessage(
        role: 'user',
        content: 'Create a daily study plan using this progress metadata:\n'
            '${jsonEncode(safeContext.toJson())}\n$_planSchema',
      ),
    ];
  }

  static List<LlmMessage> buildQuizMessages({
    required String ruleId,
    required String ruleTitle,
    required String ruleSummary,
    int questionCount = 2,
  }) {
    final count = questionCount.clamp(1, 4).toInt();
    final boundedSummary = ruleSummary.substring(0, ruleSummary.length.clamp(0, 300).toInt());
    return <LlmMessage>[
      const LlmMessage(role: 'system', content: _system),
      LlmMessage(
        role: 'user',
        content: 'Write $count multiple-choice study questions about the Tajweed rule '
            '"$ruleTitle". Educational description: $boundedSummary. '
            'Questions must test the rule name, its plain-language description or when it applies. '
            'Do NOT include Arabic Quran text, verses, translations or tafsir.\n'
            'Return ONLY JSON: {"ruleId":"$ruleId","questions":[{"id":"q1","prompt":"...",'
            '"options":["...","..."],"correctIndex":0,"explanation":"..."}]}',
      ),
    ];
  }
}
