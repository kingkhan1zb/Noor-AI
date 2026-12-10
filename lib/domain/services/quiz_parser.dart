import '../../data/models/ai_models.dart';
import 'json_parser.dart';

/// Parses bounded, structured quiz JSON from the LLM into typed Dart models.
class QuizParser {
  const QuizParser();

  static const int maxQuestions = 6;
  static const int maxOptionsPerQuestion = 6;
  static const int maxTextLength = 320;

  GeneratedQuizSet parse(String raw, {String? expectedRuleId}) {
    final json = parseJsonObject(raw);
    final rawQuestions = json['questions'];
    if (rawQuestions is! List || rawQuestions.isEmpty || rawQuestions.length > maxQuestions) {
      throw const FormatException('Expected between 1 and 6 quiz questions.');
    }

    final questions = <GeneratedQuizQuestion>[];
    for (final entry in rawQuestions) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Each quiz question must be an object.');
      }
      final prompt = _text(entry['prompt'], 'prompt');
      final optionsRaw = entry['options'];
      if (optionsRaw is! List || optionsRaw.length < 2 || optionsRaw.length > maxOptionsPerQuestion) {
        throw const FormatException('Each question needs 2 to 6 options.');
      }
      final options = optionsRaw.map((option) => _text(option, 'option')).toList(growable: false);
      final correctIndex = entry['correctIndex'];
      if (correctIndex is! int || correctIndex < 0 || correctIndex >= options.length) {
        throw const FormatException('correctIndex must point at one of the options.');
      }
      final id = (entry['id'] as String? ?? 'q_${questions.length + 1}').trim();
      if (id.isEmpty || id.length > 80) {
        throw const FormatException('Question id must be between 1 and 80 characters.');
      }
      questions.add(GeneratedQuizQuestion(
        id: id,
        prompt: prompt,
        options: options,
        correctIndex: correctIndex,
        explanation: (entry['explanation'] as String? ?? '').trim().isEmpty
            ? 'Review the rule explanation and try again.'
            : _text(entry['explanation'], 'explanation'),
      ));
    }

    final ruleId = (json['ruleId'] as String? ?? expectedRuleId ?? '').trim();
    if (ruleId.isEmpty || ruleId.length > 80) {
      throw const FormatException('Response must include a valid ruleId.');
    }
    if (expectedRuleId != null && ruleId != expectedRuleId) {
      throw FormatException('ruleId does not match the requested rule: $expectedRuleId');
    }
    return GeneratedQuizSet(ruleId: ruleId, questions: List.unmodifiable(questions));
  }

  String _text(dynamic value, String field) {
    if (value is! String) throw FormatException('$field must be a string.');
    final trimmed = value.trim();
    if (trimmed.isEmpty) throw FormatException('$field cannot be empty.');
    if (trimmed.length > maxTextLength) {
      throw FormatException('$field exceeds $maxTextLength characters.');
    }
    return trimmed;
  }
}
