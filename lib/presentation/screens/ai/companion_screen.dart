import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/ai_controller.dart';
import '../../../state/study_controller.dart';
import '../reading/reader_screen.dart';
import '../tajweed/tajweed_screen.dart';
import '../../widgets/disclaimer_banner.dart';
import '../../widgets/waveform_header.dart';

class CompanionScreen extends StatefulWidget {
  const CompanionScreen({super.key});

  @override
  State<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends State<CompanionScreen> {
  final _request = TextEditingController();

  @override
  void dispose() {
    _request.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ai = context.watch<AiController>();
    final study = context.watch<StudyController>();
    final theme = Theme.of(context);
    final plan = ai.selected;

    return Scaffold(
      appBar: AppBar(title: const Text('Study companion')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: <Widget>[
          const WaveformHeader(
            title: 'A plan shaped by your progress',
            subtitle: 'Planning, pacing and Tajweed practice — never religious rulings.',
          ),
          const SizedBox(height: 20),
          const DisclaimerBanner(),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text('Ask for a study plan', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _request,
                    maxLines: 3,
                    maxLength: 240,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Help me review my due verses in 20 minutes',
                      prefixIcon: Icon(Icons.edit_note),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: ai.busy
                        ? null
                        : () {
                            FocusScope.of(context).unfocus();
                            ai.generatePlan(_request.text);
                          },
                    icon: const Icon(Icons.auto_awesome),
                    label: Text(ai.busy ? 'Generating…' : 'Generate daily plan'),
                  ),
                  const SizedBox(height: 12),
                  Text(ai.configurationSummary, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
          if (ai.notice != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(ai.notice!, style: TextStyle(color: theme.colorScheme.primary)),
          ],
          if (ai.fallbackReason != null && ai.selected?.source != 'llm') ...<Widget>[
            const SizedBox(height: 6),
            Text('Fallback: ${ai.fallbackReason}', style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: 20),
          if (plan != null) ...<Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Chip(label: Text(plan.source.toUpperCase())),
                        const Spacer(),
                        Text('${plan.focusMinutes} min', style: theme.textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(plan.summary, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),
                    ...List.generate(plan.steps.length, (index) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          CircleAvatar(
                            radius: 13,
                            backgroundColor: theme.colorScheme.primary.withValues(alpha: .16),
                            child: Text('${index + 1}', style: TextStyle(fontSize: 11, color: theme.colorScheme.primary)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(plan.steps[index])),
                        ],
                      ),
                    )),
                    const Divider(height: 28),
                    Text('Revision tip', style: theme.textTheme.titleSmall),
                    const SizedBox(height: 6),
                    Text(plan.revisionTip),
                    if (plan.verses.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 18),
                      Text('Suggested reading ranges', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 8),
                      ...plan.verses.map((verse) {
                        final surah = study.quran.surahs
                            .where((s) => s.number == verse.surahNumber)
                            .firstOrNull;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.menu_book_outlined),
                          title: Text('${surah?.englishName ?? 'Surah ${verse.surahNumber}'} · ${verse.startVerse}–${verse.endVerse}'),
                          subtitle: Text(verse.reason),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ReaderScreen(
                                surahNumber: verse.surahNumber,
                                initialVerse: verse.startVerse,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                    if (plan.quizRuleIds.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: plan.quizRuleIds
                            .map((id) => ActionChip(
                                  label: Text(id.replaceAll('_', ' ')),
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => const TajweedScreen()),
                                  ),
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
          Text('Recent plans', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          if (ai.plans.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No generated plans yet. Your plans are cached for offline use.'),
              ),
            )
          else
            ...ai.plans.take(6).map((saved) => Card(
                  child: ListTile(
                    leading: Icon(saved.source == 'llm' ? Icons.auto_awesome : Icons.cloud_off_outlined),
                    title: Text(saved.summary, maxLines: 2),
                    subtitle: Text('${saved.source} · ${saved.steps.length} steps'),
                    onTap: () => ai.selectPlan(saved),
                  ),
                )),
          const SizedBox(height: 20),
          Text(
            'The assistant cannot write Quranic text. All verses and audio come from the bundled verified dataset and CDN.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
