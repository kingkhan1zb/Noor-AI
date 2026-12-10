import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/quran_models.dart';
import '../../../domain/services/tajweed_annotation_parser.dart';
import '../../../state/study_controller.dart';
import '../media/recitations_screen.dart';
import '../../widgets/disclaimer_banner.dart';
import '../../widgets/tajweed_text.dart';
import '../../widgets/waveform_header.dart';
import 'tajweed_lesson_screen.dart';

class TajweedScreen extends StatelessWidget {
  const TajweedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final study = context.watch<StudyController>();
    final theme = Theme.of(context);
    final rules = study.quran.tajweedRules;
    final sample = study.quran.tajweedSample('1:1');
    final sampleRules = sample == null
        ? const <TajweedRule>[]
        : const TajweedAnnotationParser()
            .parse(sample.annotatedText, rules)
            .where((s) => s.ruleId.isNotEmpty)
            .map((s) => rules.firstWhere((r) => r.id == s.ruleId))
            .toSet()
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tajweed'),
        actions: <Widget>[
          IconButton(
            tooltip: 'My recitations',
            icon: const Icon(Icons.mic_none),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const RecitationsScreen(),
              ),
            ),
          ),
        ],
      ),
      body: !study.quranLoaded && study.error == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: <Widget>[
                const WaveformHeader(
                  title: 'Read with Tajweed',
                  subtitle: 'Colour-coded annotations from a verified Quran edition.',
                ),
                const SizedBox(height: 20),
                if (sample != null) ...<Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text('Colour legend · sample ${sample.ref}', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 16),
                          TajweedText(
                            annotatedText: sample.annotatedText,
                            rules: rules,
                            fontSize: 30,
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: sampleRules.map((rule) => Chip(
                              avatar: CircleAvatar(backgroundColor: _colorFromHex(rule.color)),
                              label: Text(rule.title),
                            )).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Text('Rule-by-rule lessons', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                ...rules.map((rule) {
                  final progress = study.progressForRule(rule.id);
                  final accuracy = progress == null ? 0.0 : progress.accuracy;
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: _colorFromHex(rule.color)),
                      title: Text(rule.title),
                      subtitle: Text(
                        progress == null
                            ? '${rule.summary}\nNot started'
                            : '${rule.summary}\n${progress.attempts} answers · ${(accuracy * 100).round()}% correct',
                        maxLines: 3,
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => TajweedLessonScreen(rule: rule),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 20),
                const DisclaimerBanner(compact: true),
              ],
            ),
    );
  }
}

Color _colorFromHex(String hex) {
  final cleaned = hex.replaceFirst('#', '');
  return Color(int.parse('FF$cleaned', radix: 16));
}
