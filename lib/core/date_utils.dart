import 'package:intl/intl.dart';

DateTime startOfDay(DateTime value) => DateTime(value.year, value.month, value.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String dayKey(DateTime value) => DateFormat('yyyy-MM-dd').format(value);

String formatDate(DateTime value) => DateFormat('d MMM y').format(value);

String formatShortDate(DateTime value) => DateFormat('d MMM').format(value);

String formatTime(DateTime value) => DateFormat('HH:mm').format(value);

String formatClock(Duration value) {
  final seconds = value.inSeconds % 60;
  final minutes = value.inMinutes % 60;
  final hours = value.inHours;
  String two(int n) => n.toString().padLeft(2, '0');
  return hours > 0 ? '${two(hours)}:${two(minutes)}:${two(seconds)}' : '${two(minutes)}:${two(seconds)}';
}
