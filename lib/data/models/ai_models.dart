/// Typed request/response models for the bounded AI study-companion feature.
library;

DateTime _date(dynamic value) => DateTime.tryParse(value as String? ?? '') ?? DateTime.now();
String _dateString(DateTime value) => value.toUtc().toIso8601String();

/// Only non-scriptural progress metadata is sent to the LLM.
class StudyContext {
  const StudyContext({
    required this.uid,
    required this.request,
    required this.memorizedVerseCount,
    required this.dueRevisionCount,
    required this.streakDays,
    required this.weakRuleIds,
    required this.recentSurahNumbers,
    required this.activePlanCount,
    required this.availableMinutes,
    required this.generatedAt,
  });

  final String uid;
  final String request;
  final int memorizedVerseCount;
  final int dueRevisionCount;
  final int streakDays;
  final List<String> weakRuleIds;
  final List<int> recentSurahNumbers;
  final int activePlanCount;
  final int availableMinutes;
  final DateTime generatedAt;

  Map<String, dynamic> toJson() => {
        'request': request,
        'memorizedVerseCount': memorizedVerseCount,
        'dueRevisionCount': dueRevisionCount,
        'streakDays': streakDays,
        'weakRuleIds': weakRuleIds,
        'recentSurahNumbers': recentSurahNumbers,
        'activePlanCount': activePlanCount,
        'availableMinutes': availableMinutes,
        'generatedAt': _dateString(generatedAt),
      };

  factory StudyContext.fromJson(Map<String, dynamic> json) {
    return StudyContext(
      uid: json['uid'] as String? ?? 'demo-user',
      request: json['request'] as String? ?? '',
      memorizedVerseCount: (json['memorizedVerseCount'] as num?)?.toInt() ?? 0,
      dueRevisionCount: (json['dueRevisionCount'] as num?)?.toInt() ?? 0,
      streakDays: (json['streakDays'] as num?)?.toInt() ?? 0,
      weakRuleIds: List<String>.from(json['weakRuleIds'] as List<dynamic>? ?? const <String>[]),
      recentSurahNumbers: (json['recentSurahNumbers'] as List<dynamic>? ?? const <dynamic>[])
          .map((v) => (v as num).toInt())
          .toList(growable: false),
      activePlanCount: (json['activePlanCount'] as num?)?.toInt() ?? 0,
      availableMinutes: (json['availableMinutes'] as num?)?.toInt() ?? 20,
      generatedAt: _date(json['generatedAt']),
    );
  }
}

class GeneratedQuizQuestion {
  const GeneratedQuizQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String id;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  factory GeneratedQuizQuestion.fromJson(Map<String, dynamic> json) {
    return GeneratedQuizQuestion(
      id: json['id'] as String? ?? '',
      prompt: json['prompt'] as String? ?? '',
      options: List<String>.from(json['options'] as List<dynamic>? ?? const <String>[]),
      correctIndex: (json['correctIndex'] as num?)?.toInt() ?? 0,
      explanation: json['explanation'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'prompt': prompt,
        'options': options,
        'correctIndex': correctIndex,
        'explanation': explanation,
      };
}

class GeneratedQuizSet {
  const GeneratedQuizSet({required this.ruleId, required this.questions});

  final String ruleId;
  final List<GeneratedQuizQuestion> questions;

  factory GeneratedQuizSet.fromJson(Map<String, dynamic> json) {
    return GeneratedQuizSet(
      ruleId: json['ruleId'] as String? ?? '',
      questions: (json['questions'] as List<dynamic>? ?? const <dynamic>[])
          .map((q) => GeneratedQuizQuestion.fromJson(q as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => {
        'ruleId': ruleId,
        'questions': questions.map((q) => q.toJson()).toList(),
      };
}
