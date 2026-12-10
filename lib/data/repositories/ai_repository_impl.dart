import '../../core/ai_safety.dart';
import '../../data/models/ai_models.dart';
import '../../data/models/quran_models.dart';
import '../../data/models/user_models.dart';
import '../../data/sources/llm_client.dart';
import '../../domain/repositories/ai_repository.dart';
import '../../domain/repositories/quran_repository.dart';
import '../../domain/repositories/study_repository.dart';
import '../../domain/services/ai_response_parser.dart';
import '../../domain/services/local_plan_generator.dart';
import '../../domain/services/prompt_builder.dart';
import '../../domain/services/quiz_parser.dart';

class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl({
    required this.client,
    required this.study,
    required this.quran,
  });

  final LlmClient client;
  final StudyRepository study;
  final QuranRepository quran;

  final AiResponseParser _planParser = const AiResponseParser();
  final QuizParser _quizParser = const QuizParser();
  final LocalPlanGenerator _local = const LocalPlanGenerator();

  String? _lastFallbackReason;

  @override
  String? get lastFallbackReason => _lastFallbackReason;

  @override
  String get configurationSummary {
    if (!client.config.isConfigured) return 'Offline demo mode · deterministic local plans';
    return '${client.config.model} · max ${client.config.maxTokens} tokens · '
        '${client.config.timeoutSeconds}s timeout · ${client.config.maxRetries} retries';
  }

  @override
  Future<List<AiPlan>> cachedPlans(String uid) async {
    return study.aiPlans.where((plan) => plan.uid == uid).toList(growable: false);
  }

  @override
  Future<AiPlan> generatePlan(StudyContext context) async {
    _lastFallbackReason = null;
    final now = DateTime.now();
    final allowedSurahNumbers = quran.surahs.map((s) => s.number).toSet();
    final localPlan = _local.generate(
      context: context,
      surahs: quran.surahs,
      now: now,
      intervals: study.settings.revisionIntervalDays,
    );

    final decision = checkStudyRequest(context.request);
    if (decision.blocked) {
      _lastFallbackReason = decision.reason;
      return _withSafetySummary(localPlan, decision.reason);
    }

    if (client.config.isConfigured) {
      try {
        final raw = await client.complete(
          messages: PromptBuilder.buildPlanMessages(context),
          maxTokens: client.config.maxTokens,
          temperature: client.config.temperature,
        );
        final parsed = _planParser.parse(
          raw: raw,
          uid: context.uid,
          source: 'llm',
          promptVersion: PromptBuilder.version,
          now: now,
          allowedSurahNumbers: allowedSurahNumbers,
        );
        AiPlan plan = parsed;
        if (parsed.verses.isEmpty) {
          final json = parsed.toJson();
          json['verses'] = localPlan.verses.map((v) => v.toJson()).toList();
          plan = AiPlan.fromJson(json);
        }
        await study.saveAiPlan(plan);
        return plan;
      } on Object catch (error) {
        _lastFallbackReason = error.toString();
      }
    } else {
      _lastFallbackReason = 'No LLM key configured';
    }

    final cached = await cachedPlans(context.uid);
    if (cached.isNotEmpty) {
      final plan = cached.first;
      _lastFallbackReason ??= 'Using a cached plan generated ${plan.source}';
      return plan;
    }
    _lastFallbackReason ??= 'Using deterministic offline planner';
    await study.saveAiPlan(localPlan);
    return localPlan;
  }

  @override
  Future<GeneratedQuizSet> generateQuiz({
    required TajweedRule rule,
    required StudyContext context,
  }) async {
    final seedSet = GeneratedQuizSet(
      ruleId: rule.id,
      questions: rule.questions
          .map(
            (q) => GeneratedQuizQuestion(
              id: q.id,
              prompt: q.prompt,
              options: q.options,
              correctIndex: q.correctIndex,
              explanation: q.feedback,
            ),
          )
          .toList(growable: false),
    );
    if (!client.config.isConfigured) return seedSet;
    try {
      final raw = await client.complete(
        messages: PromptBuilder.buildQuizMessages(
          ruleId: rule.id,
          ruleTitle: rule.title,
          ruleSummary: rule.summary,
        ),
        maxTokens: 400,
        temperature: 0.2,
      );
      return _quizParser.parse(raw, expectedRuleId: rule.id);
    } on Object {
      return seedSet;
    }
  }

  AiPlan _withSafetySummary(AiPlan plan, String reason) {
    final json = plan.toJson();
    json['summary'] = reason;
    json['steps'] = <String>[
      'Ask a qualified scholar about religious rulings or tafsir',
      ...plan.steps.take(3),
    ];
    return AiPlan.fromJson(json);
  }
}
