import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/ai_models.dart';
import '../../../data/models/quran_models.dart';
import '../../../state/ai_controller.dart';
import '../../../state/study_controller.dart';
import '../../widgets/tajweed_text.dart';

class TajweedLessonScreen extends StatefulWidget {
  const TajweedLessonScreen({super.key, required this.rule});

  final TajweedRule rule;

  @override
  State<TajweedLessonScreen> createState() => _TajweedLessonScreenState();
}

class _TajweedLessonScreenState extends State<TajweedLessonScreen> {
  late List<GeneratedQuizQuestion> _questions;
  int _index = 0;
  int? _selected;
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    _questions = _seedQuestions();
  }

  List<GeneratedQuizQuestion> _seedQuestions() => widget.rule.questions
      .map(
        (q) => GeneratedQuizQuestion(
          id: q.id,
          prompt: q.prompt,
          options: q.options,
          correctIndex: q.correctIndex,
          explanation: q.feedback,
        ),
      )
      .toList(growable: false);

  Future<void> _generateQuiz() async {
    final ai = context.read<AiController>();
    await ai.generateQuiz(widget.rule);
    final generated = ai.quiz;
    if (!mounted || generated == null || generated.ruleId != widget.rule.id) return;
    setState(() {
      _questions = generated.questions;
      _index = 0;
      _selected = null;
      _answered = false;
    });
  }

  void _answer(int optionIndex) {
    if (_answered) return;
    final question = _questions[_index];
    context.read<StudyController>().recordQuizAnswer(
          TajweedQuizQuestion(
            id: question.id,
            prompt: question.prompt,
            options: question.options,
            correctIndex: question.correctIndex,
            feedback: question.explanation,
          ),
          ruleId: widget.rule.id,
          selectedIndex: optionIndex,
        );
    setState(() {
      _selected = optionIndex;
      _answered = true;
    });
  }

  void _next() {
    if (_index < _questions.length - 1) {
      setState(() {
        _index++;
        _selected = null;
        _answered = false;
      });
    } else {
      setState(() {
        _index = 0;
        _selected = null;
        _answered = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lesson complete. Your answers were saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final study = context.watch<StudyController>();
    final ai = context.watch<AiController>();
    final theme = Theme.of(context);
    final sample = study.quran.tajweedSample(widget.rule.exampleRef);
    final progress = study.progressForRule(widget.rule.id);
    final question = _questions[_index];
    final correct = _selected == question.correctIndex;

    return Scaffold(
      appBar: AppBar(title: Text(widget.rule.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      CircleAvatar(backgroundColor: _colorFromHex(widget.rule.color)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(widget.rule.title, style: theme.textTheme.titleLarge),
                            Text(widget.rule.arabicTitle, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(widget.rule.summary, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 16),
                  ...widget.rule.lesson.map(
                    (step) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Icon(Icons.check_circle_outline, size: 18),
                          const SizedBox(width: 10),
                          Expanded(child: Text(step)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    progress == null
                        ? 'Progress: not started'
                        : 'Progress: ${progress.correctAnswers}/${progress.attempts} correct',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (progress != null)
                    LinearProgressIndicator(value: progress.accuracy, backgroundColor: theme.colorScheme.outline.withValues(alpha: .2)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (sample != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text('Colour-coded sample · ${sample.ref}', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 14),
                    TajweedText(
                      annotatedText: sample.annotatedText,
                      rules: study.quran.tajweedRules,
                      fontSize: 29,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Marked with: ${widget.rule.code} · ${widget.rule.title}. Colours follow the verified Tajweed edition.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Text('Practice quiz', style: theme.textTheme.titleMedium),
                      const Spacer(),
                      Text('${_index + 1}/${_questions.length}', style: theme.textTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(question.prompt, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 14),
                  ...List.generate(question.options.length, (optionIndex) {
                    final selected = _selected == optionIndex;
                    final isCorrectOption = _answered && optionIndex == question.correctIndex;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isCorrectOption
                                ? Colors.green
                                : selected && !correct
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.outline.withValues(alpha: .3),
                          ),
                        ),
                        title: Text(question.options[optionIndex]),
                        onTap: () => _answer(optionIndex),
                      ),
                    );
                  }),
                  if (_answered) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      correct ? 'Correct. ${question.explanation}' : 'Not quite. ${question.explanation}',
                      style: TextStyle(
                        color: correct ? Colors.green : theme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _next, child: const Text('Next question')),
                  ],
                  if (ai.notice != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(ai.notice!, style: theme.textTheme.bodySmall),
                  ],
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: ai.busy ? null : _generateQuiz,
                    icon: const Icon(Icons.auto_awesome),
                    label: Text(ai.busy ? 'Generating…' : 'Generate extra quiz with AI'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Color _colorFromHex(String hex) {
  final cleaned = hex.replaceFirst('#', '');
  return Color(int.parse('FF$cleaned', radix: 16));
}
