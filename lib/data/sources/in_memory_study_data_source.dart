import 'study_remote_data_source.dart';

/// Seeded demo store used when Firebase is not configured.
///
/// Run `node scripts/fetch_seed_data.mjs` to refresh the verified Quran assets;
/// this demo data is loaded automatically on first launch in demo mode.
class InMemoryStudyDataSource implements StudyRemoteDataSource {
  InMemoryStudyDataSource({DateTime? now}) : _now = now ?? DateTime.now() {
    loadDemoSeed();
  }

  final DateTime _now;
  final Map<String, Map<String, Map<String, dynamic>>> _store =
      <String, Map<String, Map<String, dynamic>>>{};

  void loadDemoSeed() {
    const uid = 'demo-user';
    _store.clear();
    for (final collection in const <String>[
      'users',
      'bookmarks',
      'readingProgress',
      'tajweedProgress',
      'hifzPlans',
      'memorizedVerses',
      'revisionLogs',
      'aiPlans',
      'quizzes',
    ]) {
      _store[collection] = <String, Map<String, dynamic>>{};
    }

    _store['users']!['demo-user'] = {
      'uid': uid,
      'displayName': 'Guest learner',
      'themeMode': 'system',
      'readerTheme': 'night',
      'fontSize': 26.0,
      'revisionIntervalDays': <int>[1, 3, 7, 14, 30],
      'createdAt': _now.subtract(const Duration(days: 12)).toUtc().toIso8601String(),
      'updatedAt': _now.toUtc().toIso8601String(),
    };
    _store['readingProgress']![uid] = {
      'uid': uid,
      'surahNumber': 112,
      'verseNumber': 2,
      'globalNumber': 6223,
      'updatedAt': _now.subtract(const Duration(hours: 3)).toUtc().toIso8601String(),
    };
    _store['bookmarks']!['${uid}_6222'] = {
      'id': '${uid}_6222',
      'uid': uid,
      'surahNumber': 112,
      'verseNumber': 1,
      'globalNumber': 6222,
      'createdAt': _now.subtract(const Duration(days: 2)).toUtc().toIso8601String(),
    };
    _store['tajweedProgress']!['${uid}_qalaqah'] = {
      'id': '${uid}_qalaqah',
      'uid': uid,
      'ruleId': 'qalaqah',
      'correctAnswers': 2,
      'attempts': 3,
      'lastReviewedAt': _now.subtract(const Duration(days: 1)).toUtc().toIso8601String(),
    };
    _store['hifzPlans']!['${uid}_demo'] = {
      'id': '${uid}_demo',
      'uid': uid,
      'surahNumber': 112,
      'startVerse': 1,
      'endVerse': 4,
      'targetDate': _now.add(const Duration(days: 14)).toUtc().toIso8601String(),
      'createdAt': _now.subtract(const Duration(days: 4)).toUtc().toIso8601String(),
      'active': true,
    };
    _store['memorizedVerses']!['${uid}_6222'] = {
      'id': '${uid}_6222',
      'uid': uid,
      'surahNumber': 112,
      'verseNumber': 1,
      'globalNumber': 6222,
      'state': 'memorized',
      'lastReviewedAt': _now.subtract(const Duration(days: 2)).toUtc().toIso8601String(),
      'nextReviewAt': _now.subtract(const Duration(hours: 2)).toUtc().toIso8601String(),
      'reviewCount': 1,
      'planId': '${uid}_demo',
    };
    for (var day = 1; day <= 3; day++) {
      final at = _now.subtract(Duration(days: day));
      _store['revisionLogs']!['${uid}_$day'] = {
        'id': '${uid}_$day',
        'uid': uid,
        'globalNumber': 6222 - day,
        'surahNumber': 112,
        'verseNumber': 1,
        'reviewedAt': at.toUtc().toIso8601String(),
        'recalled': true,
      };
    }
  }

  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll(String uid) async {
    final result = <String, List<Map<String, dynamic>>>{};
    for (final entry in _store.entries) {
      result[entry.key] = entry.value.values
          .where((doc) => uid == 'demo-user' || doc['uid'] == uid)
          .map((doc) => Map<String, dynamic>.from(doc))
          .toList(growable: false);
    }
    return result;
  }

  @override
  Future<void> upsert({
    required String collection,
    required String docId,
    required Map<String, dynamic> data,
  }) async {
    (_store[collection] ??= <String, Map<String, dynamic>>{})[docId] =
        Map<String, dynamic>.from(data);
  }

  @override
  Future<void> remove({required String collection, required String docId}) async {
    _store[collection]?.remove(docId);
  }
}
