import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/study_controller.dart';
import '../../../data/models/quran_models.dart';
import '../../widgets/waveform_header.dart';
import 'reader_screen.dart';

enum SurahSort { revelationOrder, alphabetical, juz, revelationType }

class SurahListScreen extends StatefulWidget {
  const SurahListScreen({super.key});

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  final _search = TextEditingController();
  String _revelationFilter = 'All';
  bool _bookmarkedOnly = false;
  SurahSort _sort = SurahSort.revelationOrder;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<SurahMeta> _filtered(List<SurahMeta> surahs, Set<int> bookmarkedSurahs) {
    final query = _search.text.trim().toLowerCase();
    final result = surahs.where((surah) {
      final matchesText = query.isEmpty ||
          surah.englishName.toLowerCase().contains(query) ||
          surah.englishNameTranslation.toLowerCase().contains(query) ||
          surah.arabicName.contains(query) ||
          surah.number.toString() == query;
      final matchesRevelation = _revelationFilter == 'All' || surah.revelationType == _revelationFilter;
      final matchesBookmark = !_bookmarkedOnly || bookmarkedSurahs.contains(surah.number);
      return matchesText && matchesRevelation && matchesBookmark;
    }).toList();

    switch (_sort) {
      case SurahSort.revelationOrder:
        result.sort((a, b) => a.number.compareTo(b.number));
        break;
      case SurahSort.alphabetical:
        result.sort((a, b) => a.englishName.compareTo(b.englishName));
        break;
      case SurahSort.juz:
        result.sort((a, b) {
          final byJuz = a.juzStart.compareTo(b.juzStart);
          return byJuz != 0 ? byJuz : a.number.compareTo(b.number);
        });
        break;
      case SurahSort.revelationType:
        result.sort((a, b) {
          final byType = a.revelationType.compareTo(b.revelationType);
          return byType != 0 ? byType : a.number.compareTo(b.number);
        });
        break;
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final study = context.watch<StudyController>();
    final theme = Theme.of(context);
    final bookmarkedSurahs = study.bookmarks.map((b) => b.surahNumber).toSet();
    final surahs = _filtered(study.quran.surahs, bookmarkedSurahs);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Read the Qur’an'),
        actions: <Widget>[
          PopupMenuButton<SurahSort>(
            tooltip: 'Sort surahs',
            onSelected: (value) => setState(() => _sort = value),
            itemBuilder: (context) => const <PopupMenuEntry<SurahSort>>[
              PopupMenuItem<SurahSort>(value: SurahSort.revelationOrder, child: Text('Revelation order')),
              PopupMenuItem<SurahSort>(value: SurahSort.alphabetical, child: Text('Alphabetical')),
              PopupMenuItem<SurahSort>(value: SurahSort.juz, child: Text('Starting juz')),
              PopupMenuItem<SurahSort>(value: SurahSort.revelationType, child: Text('Revelation type')),
            ],
          ),
        ],
      ),
      body: !study.quranLoaded && study.error == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Column(
                    children: <Widget>[
                      const WaveformHeader(
                        title: 'Choose a surah',
                        subtitle: 'Verified Uthmani text with Saheeh International meanings.',
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Search name, meaning or number',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: <Widget>[
                            for (final filter in const <String>['All', 'Meccan', 'Medinan'])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(filter),
                                  selected: _revelationFilter == filter,
                                  onSelected: (_) => setState(() => _revelationFilter = filter),
                                ),
                              ),
                            ChoiceChip(
                              label: const Text('Bookmarked'),
                              selected: _bookmarkedOnly,
                              onSelected: (value) => setState(() => _bookmarkedOnly = value),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${surahs.length} surahs · $_sortLabel',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: study.error != null
                      ? Center(child: Text(study.error!, style: TextStyle(color: theme.colorScheme.error)))
                      : ListView.separated(
                          key: const Key('surah_list'),
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                          itemCount: surahs.length,
                          separatorBuilder: (_, index) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final surah = surahs[index];
                            return Card(
                              child: ListTile(
                                key: Key('surah_${surah.number}'),
                                leading: CircleAvatar(
                                  backgroundColor: theme.colorScheme.primary.withValues(alpha: .12),
                                  child: Text(
                                    '${surah.number}',
                                    style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                title: Text(surah.englishName),
                                subtitle: Text(
                                  '${surah.englishNameTranslation} · ${surah.juzLabel} · ${surah.revelationType} · ${surah.numberOfAyahs} ayahs',
                                ),
                                trailing: Icon(
                                  bookmarkedSurahs.contains(surah.number)
                                      ? Icons.bookmark
                                      : Icons.chevron_right,
                                  color: theme.colorScheme.primary,
                                ),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ReaderScreen(surahNumber: surah.number),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  String get _sortLabel => switch (_sort) {
        SurahSort.revelationOrder => 'revelation order',
        SurahSort.alphabetical => 'alphabetical',
        SurahSort.juz => 'by juz',
        SurahSort.revelationType => 'by revelation type',
      };
}
