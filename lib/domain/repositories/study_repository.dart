import '../../data/models/quran_models.dart';
import '../../data/models/user_models.dart';

abstract interface class StudyRepository {
  String get uid;

  AppSettings get settings;

  List<Bookmark> get bookmarks;

  ReadingProgress? get lastRead;

  Map<String, TajweedProgress> get tajweedProgress;

  List<HifzPlan> get hifzPlans;

  List<MemorizedVerse> get memorizedVerses;

  List<RevisionLog> get revisionLogs;

  List<AiPlan> get aiPlans;

  List<QuizAttempt> get quizAttempts;

  Future<void> hydrate(String uid);

  Future<void> updateSettings(AppSettings settings);

  Future<void> toggleBookmark(Verse verse);

  Future<void> recordReading(Verse verse);

  Future<void> recordQuizAnswer(
    TajweedQuizQuestion question, {
    required String ruleId,
    required int selectedIndex,
  });

  Future<void> createHifzPlan({
    required int surahNumber,
    required int startVerse,
    required int endVerse,
    required DateTime targetDate,
    required List<Verse> verses,
  });

  Future<void> setMemoryState(
    Verse verse, {
    required VerseMemoryState state,
    required String planId,
  });

  Future<void> applyRevisionResult(
    MemorizedVerse verse, {
    required bool recalled,
    required DateTime now,
    required List<int> intervals,
  });

  Future<void> saveAiPlan(AiPlan plan);

  Future<void> deleteHifzPlan(String planId);
}
