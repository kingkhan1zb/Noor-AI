import 'package:flutter_test/flutter_test.dart';
import 'package:noor_ai/domain/services/quiz_parser.dart';

void main() {
  const parser = QuizParser();

  test('parses fenced JSON into typed quiz models', () {
    const raw = '''
```json
{
  "ruleId": "qalaqah",
  "questions": [
    {
      "id": "q1",
      "prompt": "Which letters are qalqalah letters?",
      "options": ["ق ط ب ج د", "س ش ص ض", "م ن و ي"],
      "correctIndex": 0,
      "explanation": "These five letters echo when quiet."
    }
  ]
}
```
''';
    final parsed = parser.parse(raw, expectedRuleId: 'qalaqah');
    expect(parsed.ruleId, 'qalaqah');
    expect(parsed.questions, hasLength(1));
    expect(parsed.questions.first.correctIndex, 0);
    expect(parsed.questions.first.options.first, 'ق ط ب ج د');
    expect(parsed.questions.first.explanation, contains('echo'));
  });

  test('rejects out-of-range correctIndex', () {
    const raw = '{"ruleId":"qalaqah","questions":[{"id":"q1","prompt":"p",'
        '"options":["a","b"],"correctIndex":2,"explanation":"e"}]}';
    expect(() => parser.parse(raw), throwsFormatException);
  });

  test('rejects too many questions and mismatched rule IDs', () {
    final questions = List.generate(
      7,
      (i) => '{"id":"q$i","prompt":"p","options":["a","b"],"correctIndex":0,"explanation":"e"}',
    ).join(',');
    expect(
      () => parser.parse('{"ruleId":"x","questions":[$questions]}'),
      throwsFormatException,
    );
    expect(
      () => parser.parse(
        '{"ruleId":"other","questions":[{"id":"q1","prompt":"p","options":["a","b"],"correctIndex":0,"explanation":"e"}]}',
        expectedRuleId: 'qalaqah',
      ),
      throwsFormatException,
    );
  });

  test('rejects non-JSON text', () {
    expect(() => parser.parse('here is your quiz'), throwsFormatException);
  });
}
