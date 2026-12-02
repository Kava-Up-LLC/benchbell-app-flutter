import 'package:intl/intl.dart';

/// Times in the phone's local time (spec §2 rule 10): "11:42 am", "Mon 2:30 pm", "2 days".
abstract final class TimeFormat {
  static final _time = DateFormat('h:mm a', 'en_US');
  static final _day = DateFormat('EEE', 'en_US');
  static final _date = DateFormat('MMM d', 'en_US');

  /// "11:42 am".
  static String time(DateTime t) => _time.format(t.toLocal()).toLowerCase();

  /// Today → "Today 9:05 am"; this week → "Mon 2:30 pm"; older → "Nov 18 2:30 pm".
  static String day(DateTime t, {DateTime? now}) {
    final local = t.toLocal();
    final days = _daysAgo(local, now);
    if (days == 0) return 'Today ${time(local)}';
    if (days < 7) return '${_day.format(local)} ${time(local)}';
    return '${_date.format(local)} ${time(local)}';
  }

  /// Like [day] without "Today": "11:42 am", "Mon 2:30 pm".
  static String short(DateTime t, {DateTime? now}) {
    final local = t.toLocal();
    return _daysAgo(local, now) == 0 ? time(local) : day(local, now: now);
  }

  /// The Ready line on a job card: "Ready just now", "Ready since 11:42 am", "Ready since yesterday · 1 day",
  /// "Ready since Mon · 2 days".
  static String readySince(DateTime t, {DateTime? now}) {
    final local = t.toLocal();
    final current = (now ?? DateTime.now()).toLocal();
    if (current.difference(local).inMinutes < 1) return 'Ready just now';
    final days = _daysAgo(local, now);
    if (days == 0) return 'Ready since ${time(local)}';
    final when = days == 1 ? 'yesterday' : (days < 7 ? _day.format(local) : _date.format(local));
    return 'Ready since $when · $days ${days == 1 ? 'day' : 'days'}';
  }

  static int _daysAgo(DateTime local, DateTime? now) {
    final today = _dayOf((now ?? DateTime.now()).toLocal());
    return today.difference(_dayOf(local)).inDays;
  }

  static DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
}
