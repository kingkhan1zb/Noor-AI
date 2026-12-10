import '../../data/models/ai_models.dart';
import '../../data/models/quran_models.dart';
import '../../data/models/user_models.dart';

abstract interface class AiRepository {
  /// Returns an AI plan with `source` set to llm, cache or local.
  Future<AiPlan> generatePlan(StudyContext context);

  Future<List<AiPlan>> cachedPlans(String uid);

  /// Generates a short rule-focused quiz, falling back to vetted seed questions.
  Future<GeneratedQuizSet> generateQuiz({
    required TajweedRule rule,
    required StudyContext context,
  });

  String get configurationSummary;

  /// Why the last request used a cached or deterministic plan, if it did.
  String? get lastFallbackReason;
}
