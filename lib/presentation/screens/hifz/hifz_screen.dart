import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/date_utils.dart';
import '../../../data/models/user_models.dart';
import '../../../state/settings_controller.dart';
import '../../../state/study_controller.dart';
import '../../widgets/waveform_header.dart';

class HifzScreen extends StatefulWidget {
  const HifzScreen({super.key});

  @override
  State<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends State<HifzScreen> {
  Future<void> _showPlanForm(BuildContext context) async {
    final study = context.read<StudyController>();
    final surahs = study.quran.surahs;
    var surahNumber = 112;
    var start = 1;
    var end = 4;
    var target = DateTime.now().add(const Duration(days: 14));

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text('New Hifz plan', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 20),
                DropdownButtonFormField<int>(
                  initialValue: surahNumber,
                  decoration: const InputDecoration(labelText: 'Surah'),
                  items: surahs
                      .map((s) => DropdownMenuItem<int>(
                            value: s.number,
                            child: Text('${s.number}. ${s.englishName}'),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      surahNumber = value;
                      start = 1;
                      end = surahs.firstWhere((s) => s.number == value).numberOfAyahs < 4
                          ? surahs.firstWhere((s) => s.number == value).numberOfAyahs
                          : 4;
                    });
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: start,
                        decoration: const InputDecoration(labelText: 'From verse'),
                        items: _verseItems(surahs.firstWhere((s) => s.number == surahNumber).numberOfAyahs),
                        onChanged: (value) => setState(() => start = value ?? 1),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: end,
                        decoration: const InputDecoration(labelText: 'To verse'),
                        items: _verseItems(surahs.firstWhere((s) => s.number == surahNumber).numberOfAyahs),
                        onChanged: (value) => setState(() => end = value ?? 1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Target date'),
                  subtitle: Text(formatDate(target)),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: target,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => target = picked);
                  },
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Create plan'),
                  onPressed: () async {
                    if (end < start) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('End verse must be after the start verse.')),
                      );
                      return;
                    }
                    await study.createHifzPlan(
                      surahNumber: surahNumber,
                      startVerse: start,
                      endVerse: end,
                      targetDate: target,
                    );
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<DropdownMenuItem<int>> _verseItems(int count) =>
      <int>[for (var v = 1; v <= count; v++) v]
          .map((v) => DropdownMenuItem<int>(value: v, child: Text('$v')))
          .toList();

  void _showScheduleSettings(BuildContext context) {
    final settings = context.read<SettingsController>();
    final controller = TextEditingController(text: settings.revisionIntervals.join(', '));
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Revision schedule', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(
              'Enter positive day intervals separated by commas. A missed recall restarts at the first interval.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Intervals in days'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                final parsed = controller.text
                    .split(',')
                    .map((part) => int.tryParse(part.trim()) ?? 0)
                    .where((days) => days > 0)
                    .toList();
                if (parsed.isEmpty) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Keep at least one positive interval.')),
                  );
                  return;
                }
                settings.setRevisionIntervals(parsed);
                Navigator.of(context).pop();
              },
              child: const Text('Save schedule'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final study = context.watch<StudyController>();
    final theme = Theme.of(context);
    final due = study.dueVerses();
    final streakDays = study.revisionLogs.map((log) => dayKey(log.reviewedAt)).toSet();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hifz'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Configure revision schedule',
            icon: const Icon(Icons.schedule),
            onPressed: () => _showScheduleSettings(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showPlanForm(context),
        icon: const Icon(Icons.add),
        label: const Text('New plan'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
        children: <Widget>[
          WaveformHeader(
            title: '${study.streak} day streak',
            subtitle: 'Small, consistent reviews build durable memorisation.',
          ),
          const SizedBox(height: 20),
          Text('Today’s revision queue', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          if (due.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Nothing due today. Create a plan or enjoy a lighter day.'),
              ),
            )
          else
            ...due.map((verse) => _RevisionTile(verse: verse)),
          const SizedBox(height: 24),
          Text('Progress heatmap · last 12 weeks', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _Heatmap(days: streakDays),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: <Widget>[
              Text('Memorisation plans', style: theme.textTheme.titleMedium),
              const Spacer(),
              Text('${study.plans.length}', style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 12),
          if (study.plans.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No plans yet. Choose a surah and verse range to begin.'),
              ),
            )
          else
            ...study.plans.map((plan) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.auto_stories),
                    title: Text('Surah ${plan.surahNumber} · verses ${plan.startVerse}–${plan.endVerse}'),
                    subtitle: Text('Target ${formatDate(plan.targetDate)}'),
                    trailing: IconButton(
                      tooltip: 'Delete plan',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => study.deleteHifzPlan(plan.id),
                    ),
                  ),
                )),
          const SizedBox(height: 24),
          Text('Verse states', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          if (study.memorizedVerses.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Plan verses will appear here with memorized / needs-review states.'),
              ),
            )
          else
            ...study.memorizedVerses.map((verse) {
              final quranVerse = study.quran.verseByGlobalNumber(verse.globalNumber);
              return Card(
                child: ListTile(
                  title: Text('Surah ${verse.surahNumber}:${verse.verseNumber}'),
                  subtitle: Text(
                    '${verse.stateLabel} · next review ${formatShortDate(verse.nextReviewAt)} · ${verse.reviewCount} review(s)',
                  ),
                  trailing: quranVerse == null
                      ? null
                      : PopupMenuButton<VerseMemoryState>(
                          tooltip: 'Change verse state',
                          onSelected: (state) => study.setMemoryState(
                            quranVerse,
                            state: state,
                            planId: verse.planId,
                          ),
                          itemBuilder: (context) => const <PopupMenuEntry<VerseMemoryState>>[
                            PopupMenuItem<VerseMemoryState>(
                              value: VerseMemoryState.memorized,
                              child: Text('Memorized'),
                            ),
                            PopupMenuItem<VerseMemoryState>(
                              value: VerseMemoryState.needsReview,
                              child: Text('Needs review'),
                            ),
                          ],
                        ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _RevisionTile extends StatelessWidget {
  const _RevisionTile({required this.verse});

  final MemorizedVerse verse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Surah ${verse.surahNumber}:${verse.verseNumber}', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(verse.stateLabel, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.read<StudyController>().applyRevisionResult(verse, recalled: false),
                    icon: const Icon(Icons.replay),
                    label: const Text('Needs work'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => context.read<StudyController>().applyRevisionResult(verse, recalled: true),
                    icon: const Icon(Icons.check),
                    label: const Text('Recalled'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.days});

  final Set<String> days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateTime.now();
    final cells = <Widget>[];
    for (var i = 83; i >= 0; i--) {
      final date = DateTime(today.year, today.month, today.day).subtract(Duration(days: i));
      final active = days.contains(dayKey(date));
      cells.add(
        Semantics(
          label: '${formatDate(date)}: ${active ? 'reviewed' : 'no review'}',
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: active
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline.withValues(alpha: .18),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ),
      );
    }
    return Wrap(spacing: 5, runSpacing: 5, children: cells);
  }
}
