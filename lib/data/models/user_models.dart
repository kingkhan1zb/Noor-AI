/// Typed Firestore models for every collection used by Noor AI.
library;

DateTime _date(dynamic value) => DateTime.tryParse(value as String? ?? '') ?? DateTime.now();
String _dateString(DateTime value) => value.toUtc().toIso8601String();

class AppSettings {
  const AppSettings({
    this.uid = 'demo-user',
    this.displayName = 'Guest learner',
    this.themeMode = 'system',
    this.readerTheme = 'night',
    this.fontSize = 26,
    this.revisionIntervalDays = const <int>[1, 3, 7, 14, 30],
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String displayName;
  final String themeMode;
  final String readerTheme;
  final double fontSize;
  final List<int> revisionIntervalDays;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawIntervals = json['revisionIntervalDays'] as List<dynamic>? ?? const <int>[1, 3, 7, 14, 30];
    return AppSettings(
      uid: json['uid'] as String? ?? 'demo-user',
      displayName: json['displayName'] as String? ?? 'Guest learner',
      themeMode: json['themeMode'] as String? ?? 'system',
      readerTheme: json['readerTheme'] as String? ?? 'night',
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 26,
      revisionIntervalDays: rawIntervals.map((v) => (v as num).toInt()).toList(growable: false),
      createdAt: json['createdAt'] != null ? _date(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? _date(json['updatedAt']) : null,
    );
  }

  AppSettings copyWith({
    String? uid,
    String? displayName,
    String? themeMode,
    String? readerTheme,
    double? fontSize,
    List<int>? revisionIntervalDays,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppSettings(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      themeMode: themeMode ?? this.themeMode,
      readerTheme: readerTheme ?? this.readerTheme,
      fontSize: fontSize ?? this.fontSize,
      revisionIntervalDays: revisionIntervalDays ?? this.revisionIntervalDays,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'displayName': displayName,
        'themeMode': themeMode,
        'readerTheme': readerTheme,
        'fontSize': fontSize,
        'revisionIntervalDays': revisionIntervalDays,
        'createdAt': _dateString(createdAt ?? DateTime.now()),
        'updatedAt': _dateString(updatedAt ?? DateTime.now()),
      };
}

class Bookmark {
  const Bookmark({
    required this.id,
    required this.uid,
    required this.surahNumber,
    required this.verseNumber,
    required this.globalNumber,
    required this.createdAt,
  });

  final String id;
  final String uid;
  final int surahNumber;
  final int verseNumber;
  final int globalNumber;
  final DateTime createdAt;

  static String docId(String uid, int globalNumber) => '${uid}_$globalNumber';

  factory Bookmark.fromJson(Map<String, dynamic> json) {
    return Bookmark(
      id: json['id'] as String? ?? '',
      uid: json['uid'] as String? ?? '',
      surahNumber: (json['surahNumber'] as num).toInt(),
      verseNumber: (json['verseNumber'] as num).toInt(),
      globalNumber: (json['globalNumber'] as num).toInt(),
      createdAt: _date(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'uid': uid,
        'surahNumber': surahNumber,
        'verseNumber': verseNumber,
        'globalNumber': globalNumber,
        'createdAt': _dateString(createdAt),
      };
}

class ReadingProgress {
  const ReadingProgress({
    required this.uid,
    required this.surahNumber,
    required this.verseNumber,
    required this.globalNumber,
    required this.updatedAt,
  });

  final String uid;
  final int surahNumber;
  final int verseNumber;
  final int globalNumber;
  final DateTime updatedAt;

  factory ReadingProgress.fromJson(Map<String, dynamic> json) {
    return ReadingProgress(
      uid: json['uid'] as String? ?? '',
      surahNumber: (json['surahNumber'] as num?)?.toInt() ?? 1,
      verseNumber: (json['verseNumber'] as num?)?.toInt() ?? 1,
      globalNumber: (json['globalNumber'] as num?)?.toInt() ?? 1,
      updatedAt: _date(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'surahNumber': surahNumber,
        'verseNumber': verseNumber,
        'globalNumber': globalNumber,
        'updatedAt': _dateString(updatedAt),
      };
}

class TajweedProgress {
  const TajweedProgress({
    required this.id,
    required this.uid,
    required this.ruleId,
    required this.correctAnswers,
    required this.attempts,
    required this.lastReviewedAt,
  });

  final String id;
  final String uid;
  final String ruleId;
  final int correctAnswers;
  final int attempts;
  final DateTime lastReviewedAt;

  static String docId(String uid, String ruleId) => '${uid}_$ruleId';

  double get accuracy => attempts == 0 ? 0 : correctAnswers / attempts;

  factory TajweedProgress.fromJson(Map<String, dynamic> json) {
    return TajweedProgress(
      id: json['id'] as String? ?? '',
      uid: json['uid'] as String? ?? '',
      ruleId: json['ruleId'] as String? ?? '',
      correctAnswers: (json['correctAnswers'] as num?)?.toInt() ?? 0,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      lastReviewedAt: _date(json['lastReviewedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'uid': uid,
        'ruleId': ruleId,
        'correctAnswers': correctAnswers,
        'attempts': attempts,
        'lastReviewedAt': _dateString(lastReviewedAt),
      };
}

class HifzPlan {
  const HifzPlan({
    required this.id,
    required this.uid,
    required this.surahNumber,
    required this.startVerse,
    required this.endVerse,
    required this.targetDate,
    required this.createdAt,
    this.active = true,
  });

  final String id;
  final String uid;
  final int surahNumber;
  final int startVerse;
  final int endVerse;
  final DateTime targetDate;
  final DateTime createdAt;
  final bool active;

  factory HifzPlan.fromJson(Map<String, dynamic> json) {
    return HifzPlan(
      id: json['id'] as String? ?? '',
      uid: json['uid'] as String? ?? '',
      surahNumber: (json['surahNumber'] as num).toInt(),
      startVerse: (json['startVerse'] as num).toInt(),
      endVerse: (json['endVerse'] as num).toInt(),
      targetDate: _date(json['targetDate']),
      createdAt: _date(json['createdAt']),
      active: json['active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'uid': uid,
        'surahNumber': surahNumber,
        'startVerse': startVerse,
        'endVerse': endVerse,
        'targetDate': _dateString(targetDate),
        'createdAt': _dateString(createdAt),
        'active': active,
      };
}

enum VerseMemoryState { memorized, needsReview }

class MemorizedVerse {
  const MemorizedVerse({
    required this.id,
    required this.uid,
    required this.surahNumber,
    required this.verseNumber,
    required this.globalNumber,
    required this.state,
    required this.lastReviewedAt,
    required this.nextReviewAt,
    required this.reviewCount,
    required this.planId,
  });

  final String id;
  final String uid;
  final int surahNumber;
  final int verseNumber;
  final int globalNumber;
  final VerseMemoryState state;
  final DateTime lastReviewedAt;
  final DateTime nextReviewAt;
  final int reviewCount;
  final String planId;

  static String docId(String uid, int globalNumber) => '${uid}_$globalNumber';

  String get stateLabel =>
      state == VerseMemoryState.memorized ? 'Memorized' : 'Needs review';

  MemorizedVerse copyWith({
    VerseMemoryState? state,
    DateTime? lastReviewedAt,
    DateTime? nextReviewAt,
    int? reviewCount,
    String? planId,
  }) {
    return MemorizedVerse(
      id: id,
      uid: uid,
      surahNumber: surahNumber,
      verseNumber: verseNumber,
      globalNumber: globalNumber,
      state: state ?? this.state,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      nextReviewAt: nextReviewAt ?? this.nextReviewAt,
      reviewCount: reviewCount ?? this.reviewCount,
      planId: planId ?? this.planId,
    );
  }

  factory MemorizedVerse.fromJson(Map<String, dynamic> json) {
    return MemorizedVerse(
      id: json['id'] as String? ?? '',
      uid: json['uid'] as String? ?? '',
      surahNumber: (json['surahNumber'] as num).toInt(),
      verseNumber: (json['verseNumber'] as num).toInt(),
      globalNumber: (json['globalNumber'] as num).toInt(),
      state: json['state'] == 'needsReview'
          ? VerseMemoryState.needsReview
          : VerseMemoryState.memorized,
      lastReviewedAt: _date(json['lastReviewedAt']),
      nextReviewAt: _date(json['nextReviewAt']),
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      planId: json['planId'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'uid': uid,
        'surahNumber': surahNumber,
        'verseNumber': verseNumber,
        'globalNumber': globalNumber,
        'state': state == VerseMemoryState.memorized ? 'memorized' : 'needsReview',
        'lastReviewedAt': _dateString(lastReviewedAt),
        'nextReviewAt': _dateString(nextReviewAt),
        'reviewCount': reviewCount,
        'planId': planId,
      };
}

class RevisionLog {
  const RevisionLog({
    required this.id,
    required this.uid,
    required this.globalNumber,
    required this.surahNumber,
    required this.verseNumber,
    required this.reviewedAt,
    required this.recalled,
  });

  final String id;
  final String uid;
  final int globalNumber;
  final int surahNumber;
  final int verseNumber;
  final DateTime reviewedAt;
  final bool recalled;

  factory RevisionLog.fromJson(Map<String, dynamic> json) {
    return RevisionLog(
      id: json['id'] as String? ?? '',
      uid: json['uid'] as String? ?? '',
      globalNumber: (json['globalNumber'] as num).toInt(),
      surahNumber: (json['surahNumber'] as num?)?.toInt() ?? 1,
      verseNumber: (json['verseNumber'] as num?)?.toInt() ?? 1,
      reviewedAt: _date(json['reviewedAt']),
      recalled: json['recalled'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'uid': uid,
        'globalNumber': globalNumber,
        'surahNumber': surahNumber,
        'verseNumber': verseNumber,
        'reviewedAt': _dateString(reviewedAt),
        'recalled': recalled,
      };
}

class AiPlanReference {
  const AiPlanReference({
    required this.surahNumber,
    required this.startVerse,
    required this.endVerse,
    required this.reason,
  });

  final int surahNumber;
  final int startVerse;
  final int endVerse;
  final String reason;

  factory AiPlanReference.fromJson(Map<String, dynamic> json) {
    return AiPlanReference(
      surahNumber: (json['surahNumber'] as num?)?.toInt() ?? 1,
      startVerse: (json['startVerse'] as num?)?.toInt() ?? 1,
      endVerse: (json['endVerse'] as num?)?.toInt() ?? 1,
      reason: json['reason'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'surahNumber': surahNumber,
        'startVerse': startVerse,
        'endVerse': endVerse,
        'reason': reason,
      };
}

class AiPlan {
  const AiPlan({
    required this.id,
    required this.uid,
    required this.generatedAt,
    required this.source,
    required this.promptVersion,
    required this.summary,
    required this.focusMinutes,
    required this.steps,
    required this.verses,
    required this.revisionTip,
    required this.quizRuleIds,
  });

  final String id;
  final String uid;
  final DateTime generatedAt;
  final String source;
  final String promptVersion;
  final String summary;
  final int focusMinutes;
  final List<String> steps;
  final List<AiPlanReference> verses;
  final String revisionTip;
  final List<String> quizRuleIds;

  factory AiPlan.fromJson(Map<String, dynamic> json) {
    return AiPlan(
      id: json['id'] as String? ?? '',
      uid: json['uid'] as String? ?? '',
      generatedAt: _date(json['generatedAt']),
      source: json['source'] as String? ?? 'local',
      promptVersion: json['promptVersion'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      focusMinutes: (json['focusMinutes'] as num?)?.toInt() ?? 20,
      steps: List<String>.from(json['steps'] as List<dynamic>? ?? const <String>[]),
      verses: (json['verses'] as List<dynamic>? ?? const <dynamic>[])
          .map((v) => AiPlanReference.fromJson(v as Map<String, dynamic>))
          .toList(growable: false),
      revisionTip: json['revisionTip'] as String? ?? '',
      quizRuleIds: List<String>.from(json['quizRuleIds'] as List<dynamic>? ?? const <String>[]),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'uid': uid,
        'generatedAt': _dateString(generatedAt),
        'source': source,
        'promptVersion': promptVersion,
        'summary': summary,
        'focusMinutes': focusMinutes,
        'steps': steps,
        'verses': verses.map((v) => v.toJson()).toList(),
        'revisionTip': revisionTip,
        'quizRuleIds': quizRuleIds,
      };
}

class QuizAttempt {
  const QuizAttempt({
    required this.id,
    required this.uid,
    required this.ruleId,
    required this.questionId,
    required this.selectedIndex,
    required this.correctIndex,
    required this.answeredAt,
  });

  final String id;
  final String uid;
  final String ruleId;
  final String questionId;
  final int selectedIndex;
  final int correctIndex;
  final DateTime answeredAt;

  bool get isCorrect => selectedIndex == correctIndex;

  factory QuizAttempt.fromJson(Map<String, dynamic> json) {
    return QuizAttempt(
      id: json['id'] as String? ?? '',
      uid: json['uid'] as String? ?? '',
      ruleId: json['ruleId'] as String? ?? '',
      questionId: json['questionId'] as String? ?? '',
      selectedIndex: (json['selectedIndex'] as num?)?.toInt() ?? 0,
      correctIndex: (json['correctIndex'] as num?)?.toInt() ?? 0,
      answeredAt: _date(json['answeredAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'uid': uid,
        'ruleId': ruleId,
        'questionId': questionId,
        'selectedIndex': selectedIndex,
        'correctIndex': correctIndex,
        'answeredAt': _dateString(answeredAt),
      };
}
