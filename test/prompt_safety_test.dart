import 'package:flutter_test/flutter_test.dart';
import 'package:noor_ai/core/ai_safety.dart';
import 'package:noor_ai/data/models/ai_models.dart';
import 'package:noor_ai/domain/services/prompt_builder.dart';

StudyContext _context(String request) => StudyContext(
      uid: 'user-1',
      request: request,
      memorizedVerseCount: 4,
      dueRevisionCount: 2,
      streakDays: 3,
      weakRuleIds: const <String>['qalaqah', 'madda_normal'],
      recentSurahNumbers: const <int>[112, 113],
      activePlanCount: 1,
      availableMinutes: 20,
      generatedAt: DateTime(2026, 1, 15),
    );

void main() {
  test('system prompt forbids scripture generation and fatwas', () {
    final system = PromptBuilder.buildPlanMessages(_context('Plan 20 minutes')).first.content.toLowerCase();
    expect(system, contains('never write, translate'));
    expect(system, contains('fatwa'));
    expect(system, contains('quranic verses'));
    expect(PromptBuilder.defaultMaxTokens, lessThanOrEqualTo(1000));
    expect(PromptBuilder.defaultTemperature, lessThanOrEqualTo(0.5));
  });

  test('fatwa and verse-generation requests are blocked before LLM calls', () {
    expect(checkStudyRequest('Give me a fatwa about this').blocked, isTrue);
    expect(checkStudyRequest('Is this halal or haram?').blocked, isTrue);
    expect(checkStudyRequest('Write the Quranic verses for Surah 112').blocked, isTrue);
    expect(checkStudyRequest('Please translate the ayah').blocked, isTrue);
    expect(checkStudyRequest('Help me plan 20 minutes of revision').blocked, isFalse);
    expect(
      () => PromptBuilder.buildPlanMessages(_context('Generate Quran verses')),
      throwsArgumentError,
    );
  });

  test('prompt context contains only progress metadata, never Arabic scripture', () {
    final messages = PromptBuilder.buildPlanMessages(_context('Plan a short session'));
    final userContent = messages.last.content;
    expect(userContent, contains('"dueRevisionCount":2'));
    expect(userContent, contains('"recentSurahNumbers":[112,113]'));
    expect(containsArabicScript(userContent), isFalse);
    expect(userContent, isNot(contains('بِسۡم')));
  });

  test('prompt context is bounded', () {
    final request = 'x' * 900;
    final weak = List<String>.generate(30, (i) => 'rule_$i');
    final surahs = List<int>.generate(30, (i) => i + 1);
    final context = StudyContext(
      uid: 'u',
      request: request,
      memorizedVerseCount: 1,
      dueRevisionCount: 1,
      streakDays: 1,
      weakRuleIds: weak,
      recentSurahNumbers: surahs,
      activePlanCount: 1,
      availableMinutes: 9999,
      generatedAt: DateTime(2026, 1, 15),
    );
    final userContent = PromptBuilder.buildPlanMessages(context).last.content;
    expect(containsArabicScript(userContent), isFalse);
    expect(userContent, contains('"availableMinutes":180'));
    expect(userContent.contains('rule_12'), isFalse);
    expect(userContent.contains('"surahNumber":13'), isFalse);
  });
}
