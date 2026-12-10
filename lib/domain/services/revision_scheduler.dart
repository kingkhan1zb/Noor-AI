import 'package:noor_ai/core/date_utils.dart';

import '../../data/models/user_models.dart';

class RevisionOutcome {
  const RevisionOutcome({required this.state, required this.nextReviewAt});

  final VerseMemoryState state;
  final DateTime nextReviewAt;
}

/// Deterministic, configurable spaced-revision scheduler.
class RevisionScheduler {
  const RevisionScheduler();

  static const List<int> defaultIntervals = <int>[1, 3, 7, 14, 30];

  /// Normalises user-supplied intervals: positive, unique, ascending.
  static List<int> normalizeIntervals(Iterable<int> intervals) {
    final values = intervals.where((d) => d > 0).toSet().toList()..sort();
    return values.isEmpty ? List<int>.from(defaultIntervals) : List.unmodifiable(values);
  }

  static DateTime nextDate(DateTime from, int days) =>
      startOfDay(from).add(Duration(days: days));

  /// Applies a review result. A missed recall returns the verse to the first
  /// interval; a successful recall advances one step through the schedule.
  RevisionOutcome apply({
    required MemorizedVerse verse,
    required bool recalled,
    required DateTime now,
    List<int> intervals = defaultIntervals,
  }) {
    final days = normalizeIntervals(intervals);
    if (!recalled) {
      return RevisionOutcome(
        state: VerseMemoryState.needsReview,
        nextReviewAt: nextDate(now, days.first),
      );
    }
    final step = verse.reviewCount.clamp(0, days.length - 1);
    return RevisionOutcome(
      state: VerseMemoryState.memorized,
      nextReviewAt: nextDate(now, days[step]),
    );
  }

  /// Verses due today or earlier, needs-review verses first.
  List<MemorizedVerse> dailyQueue(
    Iterable<MemorizedVerse> verses, {
    required DateTime now,
    List<int> intervals = defaultIntervals,
  }) {
    final endOfToday = startOfDay(now).add(const Duration(days: 1));
    final due = verses.where((verse) => verse.nextReviewAt.isBefore(endOfToday)).toList();
    due.sort((a, b) {
      final stateOrder = a.state == VerseMemoryState.needsReview ? 0 : 1;
      final otherStateOrder = b.state == VerseMemoryState.needsReview ? 0 : 1;
      final byState = stateOrder.compareTo(otherStateOrder);
      if (byState != 0) return byState;
      return a.nextReviewAt.compareTo(b.nextReviewAt);
    });
    return List.unmodifiable(due);
  }

  /// Consecutive-day streak ending today or, if today is not yet studied,
  /// yesterday. Multiple logs on the same day count once.
  int streak(Iterable<RevisionLog> logs, DateTime now) {
    final days = logs.map((log) => dayKey(log.reviewedAt)).toSet();
    var cursor = startOfDay(now);
    if (!days.contains(dayKey(cursor))) cursor = cursor.subtract(const Duration(days: 1));
    if (!days.contains(dayKey(cursor))) return 0;
    var count = 0;
    while (days.contains(dayKey(cursor))) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }
}
