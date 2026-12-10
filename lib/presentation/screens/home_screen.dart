import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/date_utils.dart';
import '../../data/models/user_models.dart';
import '../../state/ai_controller.dart';
import '../../state/auth_controller.dart';
import '../../state/settings_controller.dart';
import '../../state/study_controller.dart';
import '../widgets/avatar_button.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/waveform_header.dart';
import 'ai/companion_screen.dart';
import 'hifz/hifz_screen.dart';
import 'media/recitations_screen.dart';
import 'reading/reader_screen.dart';
import 'tajweed/tajweed_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final study = context.watch<StudyController>();
    final settings = context.watch<SettingsController>();
    final auth = context.watch<AuthController>();
    final ai = context.watch<AiController>();
    final theme = Theme.of(context);
    final due = study.dueVerses();
    final lastRead = study.lastRead;
    final lastSurah = lastRead == null
        ? null
        : study.quran.surahs.where((s) => s.number == lastRead.surahNumber).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Noor AI'),
        actions: <Widget>[
          if (auth.isDemo)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Chip(
                label: const Text('Demo · offline'),
                avatar: Icon(Icons.cloud_off_outlined, size: 16, color: theme.colorScheme.primary),
              ),
            ),
          const AvatarButton(),
          IconButton(
            tooltip: 'Reading settings',
            icon: const Icon(Icons.text_fields),
            onPressed: () => _openSettings(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: <Widget>[
          WaveformHeader(
            title: 'Assalamu alaikum, ${settings.settings.displayName.split(' ').first}',
            subtitle: 'A steady, distraction-free path through the Qur’an.',
          ),
          const SizedBox(height: 20),
          if (study.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(study.error!, style: TextStyle(color: theme.colorScheme.error)),
            ),
          Row(
            children: <Widget>[
              Expanded(
                child: _MetricCard(
                  icon: Icons.local_fire_department_outlined,
                  label: 'Day streak',
                  value: '${study.streak}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  icon: Icons.repeat,
                  label: 'Due revisions',
                  value: '${due.length}',
                  highlight: due.isNotEmpty,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Today’s reminders', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  if (due.isEmpty)
                    Text(
                      'Nothing due right now. Read a short passage or add a new Hifz plan.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else
                    ...due.take(3).map(
                      (verse) => ListTile(
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primary.withValues(alpha: .14),
                          child: Text(
                            '${verse.verseNumber}',
                            style: TextStyle(color: theme.colorScheme.primary),
                          ),
                        ),
                        title: Text('Surah ${verse.surahNumber} · verse ${verse.verseNumber}'),
                        subtitle: Text(
                          verse.state == VerseMemoryState.needsReview ? 'Needs review' : 'Due for recall',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const HifzScreen()),
                        ),
                      ),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Continue reading', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Text(
                    lastRead == null
                        ? 'Start anywhere in the verified text.'
                        : '${lastSurah?.englishName ?? 'Surah ${lastRead.surahNumber}'} · verse ${lastRead.verseNumber} · ${formatShortDate(lastRead.updatedAt)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () {
                      final surah = lastRead?.surahNumber ?? 112;
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ReaderScreen(surahNumber: surah, initialVerse: lastRead?.verseNumber),
                        ),
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(lastRead == null
                        ? 'Start reading'
                        : 'Resume at ${lastRead.surahNumber}:${lastRead.verseNumber}'),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(Icons.auto_awesome, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Text('Study companion', style: theme.textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ai.selected?.summary ??
                        'Generate a short daily plan based on your actual reading and revision progress.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const CompanionScreen()),
                    ),
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(ai.selected == null ? 'Open companion' : 'View plan'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              ActionChip(
                label: const Text('Tajweed lessons'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const TajweedScreen()),
                ),
              ),
              ActionChip(
                label: const Text('Hifz plans'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const HifzScreen()),
                ),
              ),
              ActionChip(
                label: const Text('My recitations'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RecitationsScreen(),
                  ),
                ),
              ),
              ActionChip(
                label: Text(themeModeChipLabel(settings.themeMode)),
                onPressed: () => _openSettings(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const DisclaimerBanner(compact: true),
        ],
      ),
    );
  }

  String themeModeChipLabel(String mode) => switch (mode) {
        'light' => 'Day theme',
        'dark' => 'Night theme',
        _ => 'System theme',
      };

  void _openSettings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _ReadingSettingsSheet(),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: highlight ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: .6)),
            const SizedBox(height: 10),
            Text(value, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _ReadingSettingsSheet extends StatelessWidget {
  const _ReadingSettingsSheet();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Reading preferences', style: theme.textTheme.titleLarge),
          const SizedBox(height: 20),
          Text('Arabic text size: ${settings.fontSize.round()}'),
          Slider(
            value: settings.fontSize,
            min: 18,
            max: 44,
            divisions: 13,
            label: settings.fontSize.round().toString(),
            onChanged: settings.setFontSize,
          ),
          const SizedBox(height: 8),
          Text('Reading theme', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const <ButtonSegment<String>>[
              ButtonSegment<String>(value: 'night', label: Text('Night'), icon: Icon(Icons.dark_mode)),
              ButtonSegment<String>(value: 'day', label: Text('Day'), icon: Icon(Icons.light_mode)),
            ],
            selected: <String>{settings.readerTheme},
            onSelectionChanged: (values) => settings.setReaderTheme(values.first),
          ),
          const SizedBox(height: 16),
          Text('App theme', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const <ButtonSegment<String>>[
              ButtonSegment<String>(value: 'system', label: Text('System')),
              ButtonSegment<String>(value: 'light', label: Text('Light')),
              ButtonSegment<String>(value: 'dark', label: Text('Dark')),
            ],
            selected: <String>{settings.themeMode},
            onSelectionChanged: (values) => settings.setThemeMode(values.first),
          ),
          const SizedBox(height: 20),
          Text('Revision intervals (days): ${settings.revisionIntervals.join(', ')}',
              style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
