import 'package:flutter/foundation.dart';

import '../data/models/quran_models.dart';
import '../data/models/user_models.dart';
import '../domain/repositories/quran_repository.dart';
import '../domain/repositories/study_repository.dart';
import '../domain/services/revision_scheduler.dart';

class StudyController extends ChangeNotifier {
  StudyController({
    required this.quran,
    required this.repository,
  });

  final QuranRepository quran;
  final StudyRepository repository;
  final RevisionScheduler _scheduler = const RevisionScheduler();

  bool _quranLoaded = false;
  String? _error;

  bool get quranLoaded => _quranLoaded;
  String? get error => _error;

  AppSettings get settings => repository.settings;
  List<Bookmark> get bookmarks => repository.bookmarks;
  ReadingProgress? get lastRead => repository.lastRead;
  Map<String, TajweedProgress> get tajweed => repository.tajweedProgress;
  List<HifzPlan> get plans => repository.hifzPlans;
  List<MemorizedVerse> get memorizedVerses => repository.memorizedVerses;
  List<RevisionLog> get revisionLogs => repository.revisionLogs;
  String? get uid => repository.uid;

  Future<void> loadQuran() async {
    if (_quranLoaded) return;
    try {
      await quran.load();
      _quranLoaded = true;
    } on Object catch (error) {
      _error = error.toString();
    }
    notifyListeners();
  }

  Future<void> hydrate(String uid) async {
    try {
      await repository.hydrate(uid);
      _error = null;
    } on Object catch (error) {
      _error = 'Could not sync study data: $error';
    }
    notifyListeners();
  }

  bool isBookmarked(int globalNumber) =>
      bookmarks.any((bookmark) => bookmark.globalNumber == globalNumber);

  Future<void> toggleBookmark(Verse verse) async {
    await repository.toggleBookmark(verse);
    notifyListeners();
  }

  Future<void> recordReading(Verse verse) async {
    await repository.recordReading(verse);
    notifyListeners();
  }

  Future<void> recordQuizAnswer(
    TajweedQuizQuestion question, {
    required String ruleId,
    required int selectedIndex,
  }) async {
    await repository.recordQuizAnswer(question, ruleId: ruleId, selectedIndex: selectedIndex);
    notifyListeners();
  }

  Future<void> createHifzPlan({
    required int surahNumber,
    required int startVerse,
    required int endVerse,
    required DateTime targetDate,
  }) async {
    final verses = quran
        .versesForSurah(surahNumber)
        .where((v) => v.numberInSurah >= startVerse && v.numberInSurah <= endVerse)
        .toList();
    await repository.createHifzPlan(
      surahNumber: surahNumber,
      startVerse: startVerse,
      endVerse: endVerse,
      targetDate: targetDate,
      verses: verses,
    );
    notifyListeners();
  }

  Future<void> setMemoryState(
    Verse verse, {
    required VerseMemoryState state,
    required String planId,
  }) async {
    await repository.setMemoryState(verse, state: state, planId: planId);
    notifyListeners();
  }

  Future<void> applyRevisionResult(
    MemorizedVerse verse, {
    required bool recalled,
    DateTime? now,
  }) async {
    await repository.applyRevisionResult(
      verse,
      recalled: recalled,
      now: now ?? DateTime.now(),
      intervals: settings.revisionIntervalDays,
    );
    notifyListeners();
  }

  Future<void> deleteHifzPlan(String planId) async {
    await repository.deleteHifzPlan(planId);
    notifyListeners();
  }

  List<MemorizedVerse> dueVerses({DateTime? now}) =>
      _scheduler.dailyQueue(memorizedVerses, now: now ?? DateTime.now(), intervals: settings.revisionIntervalDays);

  int get streak => _scheduler.streak(revisionLogs, DateTime.now());

  TajweedProgress? progressForRule(String ruleId) => repository.tajweedProgress[ruleId];
}
