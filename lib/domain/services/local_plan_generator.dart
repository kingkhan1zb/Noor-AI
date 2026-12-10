import '../../data/models/ai_models.dart';
import '../../data/models/quran_models.dart';
import '../../data/models/user_models.dart';
import 'prompt_builder.dart';

/// Deterministic fallback plan generator; works fully offline.
class LocalPlanGenerator {
  const LocalPlanGenerator();

  AiPlan generate({
    required StudyContext context,
    required List<SurahMeta> surahs,
    required DateTime now,
    String source = 'local',
    List<int> intervals = const <int>[1, 3, 7, 14, 30],
  }) {
    final known = surahs.map((s) => s.number).toSet();
    final requested = <int>[...context.recentSurahNumbers, 112, 113, 114, 1];
    final selected = <int>[];
    for (final number in requested) {
      if (known.contains(number) && !selected.contains(number) && selected.length < 2) {
        selected.add(number);
      }
    }
    final byNumber = {for (final s in surahs) s.number: s};
    final references = selected.map((number) {
      final meta = byNumber[number]!;
      final end = number == 1 ? 7 : (meta.numberOfAyahs < 5 ? meta.numberOfAyahs : 5);
      return AiPlanReference(
        surahNumber: number,
        startVerse: 1,
        endVerse: end,
        reason: number == 1
            ? 'A short, familiar daily recitation anchor'
            : 'A concise range suitable for focused memorisation practice',
      );
    }).toList(growable: false);

    final minutes = context.availableMinutes.clamp(10, 60).toInt();
    final steps = <String>[
      if (context.dueRevisionCount > 0)
        'Review the ${context.dueRevisionCount} verse(s) due today before adding new material'
      else
        'Open the reading view and set a calm, steady pace',
      'Read the selected range once with the verified text and audio controls',
      if (context.memorizedVerseCount > 0)
        'Recite from memory, then check against the verified text'
      else
        'Listen once, then repeat short phrases aloud',
      if (context.weakRuleIds.isNotEmpty)
        'Practise ${context.weakRuleIds.take(2).join(" and ")} in the Tajweed lessons'
      else
        'Complete one short Tajweed lesson and quiz',
      'Mark each verse memorized or needs review so tomorrow is planned accurately',
    ];

    final summary = context.dueRevisionCount > 0
        ? 'Clear ${context.dueRevisionCount} due revision(s), then study one short range in $minutes minutes.'
        : 'Build a steady $minutes-minute session around one short reading range.';

    return AiPlan(
      id: '${context.uid}_${now.microsecondsSinceEpoch}',
      uid: context.uid,
      generatedAt: now,
      source: source,
      promptVersion: PromptBuilder.version,
      summary: summary,
      focusMinutes: minutes,
      steps: steps,
      verses: references,
      revisionTip: 'Review after ${intervals.first} day, then ${intervals.skip(1).take(3).join(", ")} and ${intervals.last} days as recall becomes secure.',
      quizRuleIds: context.weakRuleIds.isEmpty
          ? const <String>['ham_wasl', 'qalaqah']
          : context.weakRuleIds.take(3).toList(),
    );
  }
}
