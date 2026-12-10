import 'package:flutter_test/flutter_test.dart';
import 'package:noor_ai/core/date_utils.dart';
import 'package:noor_ai/data/models/user_models.dart';
import 'package:noor_ai/domain/services/revision_scheduler.dart';

MemorizedVerse _verse({
  required DateTime now,
  VerseMemoryState state = VerseMemoryState.memorized,
  int reviewCount = 0,
  int globalNumber = 6222,
}) {
  return MemorizedVerse(
    id: 'uid_$globalNumber',
    uid: 'uid',
    surahNumber: 112,
    verseNumber: 1,
    globalNumber: globalNumber,
    state: state,
    lastReviewedAt: now.subtract(const Duration(days: 1)),
    nextReviewAt: now,
    reviewCount: reviewCount,
    planId: 'plan',
  );
}

RevisionLog _log(DateTime at) => RevisionLog(
      id: at.microsecondsSinceEpoch.toString(),
      uid: 'uid',
      globalNumber: 6222,
      surahNumber: 112,
      verseNumber: 1,
      reviewedAt: at,
      recalled: true,
    );

void main() {
  final now = DateTime(2026, 1, 15, 14, 30);
  const scheduler = RevisionScheduler();

  test('normalises intervals to positive ascending unique days', () {
    expect(RevisionScheduler.normalizeIntervals(const <int>[7, 1, 0, 3, 3, -2]), <int>[1, 3, 7]);
    expect(RevisionScheduler.normalizeIntervals(const <int>[0, -1]), RevisionScheduler.defaultIntervals);
  });

  test('successful recall advances one step in the configured schedule', () {
    final result = scheduler.apply(
      verse: _verse(now: now, reviewCount: 1),
      recalled: true,
      now: now,
      intervals: const <int>[1, 3, 7],
    );
    expect(result.state, VerseMemoryState.memorized);
    expect(result.nextReviewAt, DateTime(2026, 1, 18));
  });

  test('missed recall resets to needs-review and the first interval', () {
    final result = scheduler.apply(
      verse: _verse(now: now, reviewCount: 4),
      recalled: false,
      now: now,
      intervals: const <int>[1, 3, 7],
    );
    expect(result.state, VerseMemoryState.needsReview);
    expect(result.nextReviewAt, DateTime(2026, 1, 16));
  });

  test('daily queue contains only due verses and prioritises needs-review', () {
    final needsReview = _verse(
      now: now,
      state: VerseMemoryState.needsReview,
      globalNumber: 6223,
    ).copyWith(nextReviewAt: now.subtract(const Duration(days: 2)));
    final dueLater = _verse(now: now, globalNumber: 6224)
        .copyWith(nextReviewAt: now.subtract(const Duration(hours: 1)));
    final notDue = _verse(now: now, globalNumber: 6225)
        .copyWith(nextReviewAt: now.add(const Duration(days: 2)));

    final queue = scheduler.dailyQueue(
      <MemorizedVerse>[notDue, dueLater, needsReview],
      now: now,
      intervals: const <int>[1, 3, 7],
    );

    expect(queue.map((v) => v.globalNumber), <int>[6223, 6224]);
  });

  test('streak counts consecutive days ending today or yesterday', () {
    final logs = <RevisionLog>[
      _log(DateTime(2026, 1, 15, 8)),
      _log(DateTime(2026, 1, 15, 20)),
      _log(DateTime(2026, 1, 14)),
      _log(DateTime(2026, 1, 13)),
      _log(DateTime(2026, 1, 10)),
    ];
    expect(scheduler.streak(logs, now), 3);

    final withoutToday = logs.where((log) => !isSameDay(log.reviewedAt, now)).toList();
    expect(scheduler.streak(withoutToday, now), 2);
    expect(scheduler.streak(const <RevisionLog>[], now), 0);
  });
}
