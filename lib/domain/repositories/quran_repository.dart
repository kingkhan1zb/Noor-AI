import '../../data/models/quran_models.dart';

abstract interface class QuranRepository {
  Future<void> load();

  List<SurahMeta> get surahs;

  List<Verse> versesForSurah(int surahNumber);

  Verse? verseByGlobalNumber(int globalNumber);

  Verse? firstVerseOfSurah(int surahNumber);

  List<TajweedRule> get tajweedRules;

  List<TajweedSample> get tajweedSamples;

  TajweedSample? tajweedSample(String ref);

  Map<String, String> get sourceAttribution;
}
