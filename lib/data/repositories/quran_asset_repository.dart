import 'dart:convert';

import 'package:flutter/services.dart';

import '../../data/models/quran_models.dart';
import '../../domain/repositories/quran_repository.dart';

class QuranAssetRepository implements QuranRepository {
  QuranAssetRepository({AssetBundle? assetBundle})
      : assetBundle = assetBundle ?? rootBundle;

  final AssetBundle assetBundle;

  List<SurahMeta> _surahs = <SurahMeta>[];
  final Map<int, List<Verse>> _versesBySurah = <int, List<Verse>>{};
  final Map<int, Verse> _versesByGlobal = <int, Verse>{};
  List<TajweedRule> _rules = <TajweedRule>[];
  final Map<String, TajweedSample> _samples = <String, TajweedSample>{};
  Map<String, String> _source = <String, String>{};

  @override
  List<SurahMeta> get surahs => List.unmodifiable(_surahs);

  @override
  List<TajweedRule> get tajweedRules => List.unmodifiable(_rules);

  @override
  List<TajweedSample> get tajweedSamples => List.unmodifiable(_samples.values);

  @override
  Map<String, String> get sourceAttribution => Map.unmodifiable(_source);

  @override
  Future<void> load() async {
    if (_surahs.isNotEmpty) return;
    final datasetJson = await _loadText('assets/quran/quran_dataset.json');
    final dataset = jsonDecode(datasetJson) as Map<String, dynamic>;
    _source = (dataset['source'] as Map<String, dynamic>? ?? const <String, dynamic>{}).map(
      (key, value) => MapEntry(key, value.toString()),
    );

    _surahs = (dataset['surahs'] as List<dynamic>)
        .map((item) => SurahMeta.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
    for (final item in dataset['verses'] as List<dynamic>) {
      final verse = Verse.fromJson(item as Map<String, dynamic>);
      (_versesBySurah[verse.surahNumber] ??= <Verse>[]).add(verse);
      _versesByGlobal[verse.globalNumber] = verse;
    }
    for (final entry in _versesBySurah.entries) {
      entry.value.sort((a, b) => a.numberInSurah.compareTo(b.numberInSurah));
    }

    final tajweedJson = await _loadText('assets/quran/tajweed_samples.json');
    final tajweed = jsonDecode(tajweedJson) as Map<String, dynamic>;
    for (final item in tajweed['samples'] as List<dynamic>) {
      final sample = TajweedSample.fromJson(item as Map<String, dynamic>);
      _samples[sample.ref] = sample;
    }

    final seedJson = await _loadText('assets/seed/tajweed_seed.json');
    final seed = jsonDecode(seedJson) as Map<String, dynamic>;
    _rules = (seed['rules'] as List<dynamic>)
        .map((item) => TajweedRule.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  /// Decodes asset bytes directly. `AssetBundle.loadString` delegates large
  /// payloads to a background isolate via `compute`, which is unnecessary here
  /// and can stall in constrained test environments.
  Future<String> _loadText(String key) async {
    final data = await assetBundle.load(key);
    return utf8.decode(Uint8List.sublistView(data));
  }

  @override
  List<Verse> versesForSurah(int surahNumber) =>
      List.unmodifiable(_versesBySurah[surahNumber] ?? const <Verse>[]);

  @override
  Verse? verseByGlobalNumber(int globalNumber) => _versesByGlobal[globalNumber];

  @override
  Verse? firstVerseOfSurah(int surahNumber) {
    final verses = _versesBySurah[surahNumber];
    return verses == null || verses.isEmpty ? null : verses.first;
  }

  @override
  TajweedSample? tajweedSample(String ref) => _samples[ref];
}
