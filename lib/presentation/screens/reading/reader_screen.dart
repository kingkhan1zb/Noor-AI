import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/date_utils.dart';
import '../../../data/models/quran_models.dart';
import '../../../state/audio_controller.dart';
import '../../../state/settings_controller.dart';
import '../../../state/study_controller.dart';
import '../../widgets/waveform_header.dart';

enum AuxDisplay { translation, transliteration, both, none }

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.surahNumber,
    this.initialVerse,
  });

  final int surahNumber;
  final int? initialVerse;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final ScrollController _scroll = ScrollController();
  AuxDisplay _aux = AuxDisplay.translation;
  bool _didJump = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _jumpToVerse(int verseNumber, int verseCount) {
    final index = (verseNumber - 1).clamp(0, verseCount - 1).toInt();
    _scroll.jumpTo(index * 210.0);
  }

  String _auxText(Verse verse) => switch (_aux) {
        AuxDisplay.translation => verse.translation,
        AuxDisplay.transliteration => verse.transliteration,
        AuxDisplay.both => '${verse.translation}\n\n${verse.transliteration}',
        AuxDisplay.none => '',
      };

  @override
  Widget build(BuildContext context) {
    final study = context.watch<StudyController>();
    final settings = context.watch<SettingsController>();
    final audio = context.watch<AudioController>();
    final theme = Theme.of(context);
    final night = settings.readerTheme == 'night';
    final readerBackground = night ? const Color(0xFF0B1117) : const Color(0xFFF6F1E8);
    final readerSurface = night ? const Color(0xFF121B24) : Colors.white;
    final readerOnSurface = night ? Colors.white : const Color(0xFF14202A);
    final meta = study.quran.surahs.where((s) => s.number == widget.surahNumber).firstOrNull;
    final verses = study.quran.versesForSurah(widget.surahNumber);

    if (!study.quranLoaded && study.error == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (meta == null || verses.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reading')),
        body: Center(child: Text(study.error ?? 'This surah is not available in the bundled verified text.')),
      );
    }

    if (!_didJump && widget.initialVerse != null && verses.isNotEmpty) {
      _didJump = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _jumpToVerse(widget.initialVerse!, verses.length);
      });
    }

    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(surface: readerSurface, onSurface: readerOnSurface),
        cardTheme: theme.cardTheme.copyWith(color: readerSurface),
      ),
      child: Scaffold(
        backgroundColor: readerBackground,
        appBar: AppBar(
          backgroundColor: readerBackground,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(meta.englishName),
              Text(
                '${meta.englishNameTranslation} · ${meta.juzLabel}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          actions: <Widget>[
            IconButton(
              tooltip: 'Adjust text and theme',
              icon: const Icon(Icons.text_fields),
              onPressed: () => _showReaderSettings(context),
            ),
            IconButton(
              tooltip: 'Play a verse range',
              icon: const Icon(Icons.queue_music_outlined),
              onPressed: () => _showRangeSheet(context, verses),
            ),
            PopupMenuButton<String>(
              tooltip: 'More options',
              onSelected: (value) {
                if (value == 'resume' && study.lastRead != null) {
                  _jumpToVerse(study.lastRead!.verseNumber, verses.length);
                }
                if (value == 'sources') _showSources(context);
              },
              itemBuilder: (context) => const <PopupMenuEntry<String>>[
                PopupMenuItem<String>(value: 'resume', child: Text('Jump to last read')),
                PopupMenuItem<String>(value: 'sources', child: Text('Verified data sources')),
              ],
            ),
          ],
        ),
        body: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  WaveformHeader(
                    title: meta.arabicName,
                    subtitle: '${meta.numberOfAyahs} ayahs · ${meta.revelationType} · ${meta.juzLabel}',
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<AuxDisplay>(
                    segments: const <ButtonSegment<AuxDisplay>>[
                      ButtonSegment<AuxDisplay>(value: AuxDisplay.translation, label: Text('Meaning')),
                      ButtonSegment<AuxDisplay>(value: AuxDisplay.transliteration, label: Text('Transliteration')),
                      ButtonSegment<AuxDisplay>(value: AuxDisplay.both, label: Text('Both')),
                      ButtonSegment<AuxDisplay>(value: AuxDisplay.none, label: Text('Arabic only')),
                    ],
                    selected: <AuxDisplay>{_aux},
                    onSelectionChanged: (values) => setState(() => _aux = values.first),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                itemCount: verses.length,
                separatorBuilder: (_, index) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final verse = verses[index];
                  final bookmarked = study.isBookmarked(verse.globalNumber);
                  final aux = _auxText(verse);
                  return Semantics(
                    label: 'Surah ${widget.surahNumber} verse ${verse.numberInSurah}. Tap to mark as last read.',
                    child: Card(
                      key: Key('verse_${verse.globalNumber}'),
                      surfaceTintColor: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => study.recordReading(verse),
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  CircleAvatar(
                                    radius: 17,
                                    backgroundColor: theme.colorScheme.primary.withValues(alpha: .14),
                                    child: Text(
                                      '${verse.numberInSurah}',
                                      style: TextStyle(fontSize: 12, color: theme.colorScheme.primary),
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    key: Key('bookmark_${verse.globalNumber}'),
                                    tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark this verse',
                                    icon: Icon(
                                      bookmarked ? Icons.bookmark : Icons.bookmark_border,
                                      color: theme.colorScheme.primary,
                                    ),
                                    onPressed: () => study.toggleBookmark(verse),
                                  ),
                                  IconButton(
                                    key: Key('play_${verse.globalNumber}'),
                                    tooltip: 'Play verified recitation',
                                    icon: const Icon(Icons.play_circle_outline),
                                    onPressed: () => audio.playVerse(verse),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Directionality(
                                textDirection: TextDirection.rtl,
                                child: Text(
                                  verse.arabic,
                                  key: Key('arabic_${verse.globalNumber}'),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: settings.fontSize,
                                    height: 2.0,
                                    color: readerOnSurface,
                                  ),
                                ),
                              ),
                              if (aux.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 16),
                                Text(
                                  aux,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: readerOnSurface.withValues(alpha: .78),
                                    height: 1.5,
                                  ),
                                ),
                              ],
                              if (verse.sajda) ...<Widget>[
                                const SizedBox(height: 8),
                                Text('Sajdah', style: TextStyle(color: theme.colorScheme.primary)),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (audio.currentReference != null) _AudioBar(audio: audio, theme: theme),
          ],
        ),
      ),
    );
  }

  void _showReaderSettings(BuildContext context) {
    final settings = context.read<SettingsController>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Reading display', style: Theme.of(context).textTheme.titleLarge),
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
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const <ButtonSegment<String>>[
                ButtonSegment<String>(value: 'night', label: Text('Night'), icon: Icon(Icons.dark_mode)),
                ButtonSegment<String>(value: 'day', label: Text('Day'), icon: Icon(Icons.light_mode)),
              ],
              selected: <String>{settings.readerTheme},
              onSelectionChanged: (values) => context.read<SettingsController>().setReaderTheme(values.first),
            ),
          ],
        ),
      ),
    );
  }

  void _showRangeSheet(BuildContext context, List<Verse> verses) {
    var start = 1;
    var end = verses.length;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text('Play a verse range', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: start,
                      decoration: const InputDecoration(labelText: 'From verse'),
                      items: <int>[for (var v = 1; v <= verses.length; v++) v]
                          .map((v) => DropdownMenuItem<int>(value: v, child: Text('$v')))
                          .toList(),
                      onChanged: (value) => setState(() => start = value ?? 1),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: end,
                      decoration: const InputDecoration(labelText: 'To verse'),
                      items: <int>[for (var v = 1; v <= verses.length; v++) v]
                          .map((v) => DropdownMenuItem<int>(value: v, child: Text('$v')))
                          .toList(),
                      onChanged: (value) => setState(() => end = value ?? verses.length),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: Text('Play verses $start–${end < start ? start : end}'),
                onPressed: () {
                  final from = start - 1;
                  final to = (end < start ? start : end);
                  context.read<AudioController>().playVerses(
                        verses.sublist(from, to),
                        label: 'Surah ${widget.surahNumber} · $start–$to',
                      );
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSources(BuildContext context) {
    final quran = context.read<StudyController>().quran;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Verified data sources'),
        content: SingleChildScrollView(
          child: Text(
            quran.sourceAttribution.entries
                .map((entry) => '${entry.key}: ${entry.value}')
                .join('\n\n'),
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
        ],
      ),
    );
  }
}

class _AudioBar extends StatelessWidget {
  const _AudioBar({required this.audio, required this.theme});

  final AudioController audio;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final maxSeconds = audio.duration.inSeconds > 0 ? audio.duration.inSeconds.toDouble() : 1.0;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outline.withValues(alpha: .4))),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (audio.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(audio.error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
            ),
          Row(
            children: <Widget>[
              Icon(Icons.graphic_eq, color: theme.colorScheme.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(audio.label, style: theme.textTheme.bodySmall)),
              Text('${formatClock(audio.position)} / ${formatClock(audio.duration)}',
                  style: theme.textTheme.bodySmall),
            ],
          ),
          Slider(
            value: audio.position.inSeconds.toDouble().clamp(0.0, maxSeconds),
            max: maxSeconds,
            onChanged: audio.duration.inSeconds > 0 ? (value) => audio.seek(Duration(seconds: value.toInt())) : null,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconButton(
                tooltip: 'Previous verse',
                icon: const Icon(Icons.skip_previous),
                onPressed: audio.canSkipBack ? () => audio.skip(delta: -1) : null,
              ),
              IconButton.filled(
                tooltip: audio.playing ? 'Pause' : 'Resume',
                icon: Icon(audio.playing ? Icons.pause : Icons.play_arrow),
                onPressed: audio.toggle,
              ),
              IconButton(
                tooltip: 'Next verse',
                icon: const Icon(Icons.skip_next),
                onPressed: audio.canSkipForward ? () => audio.skip(delta: 1) : null,
              ),
              IconButton(
                tooltip: 'Stop',
                icon: const Icon(Icons.stop_circle_outlined),
                onPressed: audio.stop,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
