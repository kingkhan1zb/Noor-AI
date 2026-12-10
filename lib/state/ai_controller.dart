import 'package:flutter/foundation.dart';

import '../core/ai_safety.dart';
import '../data/models/ai_models.dart';
import '../data/models/quran_models.dart';
import '../data/models/user_models.dart';
import '../domain/repositories/ai_repository.dart';
import '../domain/repositories/quran_repository.dart';
import '../domain/repositories/study_repository.dart';
import '../domain/services/revision_scheduler.dart';

class AiController extends ChangeNotifier {
  AiController({
    required this.repository,
    required this.study,
    required this.quran,
  });

  final AiRepository repository;
  final StudyRepository study;
  final QuranRepository quran;
  final RevisionScheduler _scheduler = const RevisionScheduler();

  List<AiPlan> _plans = <AiPlan>[];
  AiPlan? _selected;
  GeneratedQuizSet? _quiz;
  String? _notice;
  bool _busy = false;

  List<AiPlan> get plans => List.unmodifiable(_plans);
  AiPlan? get selected => _selected;
  GeneratedQuizSet? get quiz => _quiz;
  String? get notice => _notice;
  bool get busy => _busy;
  String get disclaimer => aiDisclaimer;
  String get configurationSummary => repository.configurationSummary;
  String? get fallbackReason => repository.lastFallbackReason;

  Future<void> load() async {
    _plans = await repository.cachedPlans(study.uid);
    if (_selected == null && _plans.isNotEmpty) _selected = _plans.first;
    notifyListeners();
  }

  StudyContext buildContext(String request) {
    final now = DateTime.now();
    final due = _scheduler.dailyQueue(
      study.memorizedVerses,
      now: now,
      intervals: study.settings.revisionIntervalDays,
    );
    final weakRules = study.tajweedProgress.entries
        .where((entry) => entry.value.accuracy < 0.8)
        .map((entry) => entry.key)
        .toList()
      ..sort();
    final recent = <int>{
      if (study.lastRead != null) study.lastRead!.surahNumber,
      ...study.bookmarks.map((b) => b.surahNumber),
      ...study.hifzPlans.map((p) => p.surahNumber),
    }.toList()
      ..sort();

    return StudyContext(
      uid: study.uid,
      request: request,
      memorizedVerseCount: study.memorizedVerses.length,
      dueRevisionCount: due.length,
      streakDays: _scheduler.streak(study.revisionLogs, now),
      weakRuleIds: weakRules.take(6).toList(),
      recentSurahNumbers: recent.take(8).toList(),
      activePlanCount: study.hifzPlans.length,
      availableMinutes: 20,
      generatedAt: now,
    );
  }

  Future<void> generatePlan(String request) async {
    final safety = checkStudyRequest(request);
    if (safety.blocked) {
      _notice = safety.reason;
      notifyListeners();
      return;
    }
    _busy = true;
    _notice = null;
    notifyListeners();
    try {
      final plan = await repository.generatePlan(buildContext(request));
      _plans = await repository.cachedPlans(study.uid);
      if (!_plans.any((p) => p.id == plan.id)) {
        _plans = <AiPlan>[plan, ..._plans];
      }
      _selected = plan;
      _notice = plan.source == 'llm'
          ? 'Generated from your current progress.'
          : 'Offline plan generated from your current progress.';
    } on Object catch (error) {
      _notice = 'Could not generate a plan: $error';
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> generateQuiz(TajweedRule rule) async {
    _busy = true;
    notifyListeners();
    try {
      _quiz = await repository.generateQuiz(rule: rule, context: buildContext(''));
      _notice = 'Quiz ready — vetted seed questions were used when offline.';
    } on Object catch (error) {
      _notice = 'Could not prepare a quiz: $error';
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void selectPlan(AiPlan plan) {
    _selected = plan;
    notifyListeners();
  }

  void clearQuiz() {
    _quiz = null;
    notifyListeners();
  }
}
