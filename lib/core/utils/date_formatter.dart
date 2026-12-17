import 'package:intl/intl.dart';

abstract final class DateFormatter {
  static final DateFormat _day = DateFormat('EEEE, d MMMM');
  static final DateFormat _time = DateFormat('h:mm a');

  static String day(DateTime date) => _day.format(date);

  static String time(DateTime date) => _time.format(date);

  static bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  /// Short countdown such as "now", "in 8s", "in 3m".
  static String countdown(DateTime target, DateTime now) {
    final seconds = target.difference(now).inSeconds;
    if (seconds <= 0) return 'now';
    if (seconds < 60) return 'in ${seconds}s';
    final minutes = (seconds / 60).ceil();
    return 'in ${minutes}m';
  }

  static String greeting(DateTime now) {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
