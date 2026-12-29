import '../classes/moment.dart';
import 'int.dart';

/// Helpers for working with [DateTime] values.
///
/// Day-based helpers use the calendar, not 24-hour blocks, so they stay
/// correct across daylight saving changes. UTC values stay UTC.
///
/// ```dart
/// final now = DateTime.now();
/// now.startOfDay;          // today at 00:00
/// now.addMonths(1);        // same day next month
/// now.toDateString();      // '2026-11-09'
/// someDate.timeAgo();      // '3 hours ago'
/// ```
extension DateTimeExtensions on DateTime {
  /// The current time, in the same time zone as this value.
  DateTime get _now => isUtc ? DateTime.now().toUtc() : DateTime.now();

  /// Midnight at the start of this day.
  DateTime get startOfDay =>
      copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0);

  /// The last microsecond of this day (23:59:59.999999).
  DateTime get endOfDay => copyWith(
    hour: 23,
    minute: 59,
    second: 59,
    millisecond: 999,
    microsecond: 999,
  );

  /// Midnight on the first day of this month.
  DateTime get startOfMonth => startOfDay.copyWith(day: 1);

  /// The last microsecond of the last day of this month.
  DateTime get endOfMonth => endOfDay.copyWith(day: daysInMonth);

  /// Midnight on the 1st of January of this year.
  DateTime get startOfYear => startOfDay.copyWith(month: 1, day: 1);

  /// The last microsecond of the 31st of December of this year.
  DateTime get endOfYear => endOfDay.copyWith(month: 12, day: 31);

  /// How many days this month has.
  ///
  /// ```dart
  /// DateTime(2024, 2).daysInMonth; // 29
  /// ```
  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  /// Whether this date falls in a leap year.
  bool get isLeapYear => (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;

  /// Whether this date is a Saturday or Sunday.
  bool get isWeekend =>
      weekday == DateTime.saturday || weekday == DateTime.sunday;

  /// Whether this date is Monday to Friday.
  bool get isWeekday => !isWeekend;

  /// Whether this moment has already happened.
  bool get isPast => isBefore(DateTime.now());

  /// Whether this moment has not happened yet.
  bool get isFuture => isAfter(DateTime.now());

  /// Whether this falls on the same calendar day as [other].
  ///
  /// Only the year, month and day are compared; the time is ignored.
  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  /// Whether this falls in the same month and year as [other].
  bool isSameMonth(DateTime other) =>
      year == other.year && month == other.month;

  /// Whether this date is today.
  bool get isToday => isSameDay(_now);

  /// Whether this date was yesterday.
  bool get isYesterday => isSameDay(_now.addDays(-1));

  /// Whether this date is tomorrow.
  bool get isTomorrow => isSameDay(_now.addDays(1));

  /// Moves this date by [days] calendar days, keeping the time of day.
  ///
  /// Unlike `add(Duration(days: n))`, the time stays the same across
  /// daylight saving changes. Use a negative number to go back.
  DateTime addDays(int days) => copyWith(day: day + days);

  /// Moves this date by [months] calendar months.
  ///
  /// If the new month is too short, the day is clamped to its last day,
  /// so the 31st of January plus one month is the 28th (or 29th) of
  /// February. Use a negative number to go back.
  DateTime addMonths(int months) {
    final DateTime firstOfTarget = copyWith(month: month + months, day: 1);
    final int lastDay = firstOfTarget.daysInMonth;

    return firstOfTarget.copyWith(day: day > lastDay ? lastDay : day);
  }

  /// Moves this date by [years] calendar years.
  ///
  /// The 29th of February becomes the 28th in years that aren't leap years.
  DateTime addYears(int years) => addMonths(years * DateTime.monthsPerYear);

  /// How many whole years have passed since this date.
  ///
  /// Handy for working out someone's age from their birthday. Pass [on] to
  /// measure up to a different date instead of now.
  int yearsSince({DateTime? on}) {
    final DateTime end = on ?? _now;
    final bool hadBirthday =
        end.month > month || (end.month == month && end.day >= day);

    return end.year - year - (hadBirthday ? 0 : 1);
  }

  /// The full name of this date's month, like `November`.
  ///
  /// Pass [short] for the three-letter version, like `Nov`.
  String monthName({bool short = false}) =>
      month.toMonthName(isHalfName: short);

  /// The full name of this date's weekday, like `Monday`.
  ///
  /// Pass [short] for the three-letter version, like `Mon`.
  String weekdayName({bool short = false}) =>
      weekday.toWeekDay(isHalfName: short);

  /// The date as `yyyy-MM-dd`, like `2026-11-09`.
  String toDateString() => '${_pad(year, 4)}-${_pad(month)}-${_pad(day)}';

  /// The time as `HH:mm:ss`, like `14:05:09`.
  String toTimeString() => '${_pad(hour)}:${_pad(minute)}:${_pad(second)}';

  /// Describes how long ago (or how far ahead) this is, like `3 hours ago`.
  ///
  /// Anything within a minute gives `just now`. Future dates read like
  /// `in 2 days`. Pass [from] to compare against a time other than now.
  String timeAgo({DateTime? from}) {
    final Duration difference = (from ?? DateTime.now()).difference(this);
    final bool future = difference.isNegative;
    final Duration gap = difference.abs();

    final String amount;
    if (gap.inMinutes < 1) {
      return 'just now';
    } else if (gap.inHours < 1) {
      amount = _plural(gap.inMinutes, 'minute');
    } else if (gap.inDays < 1) {
      amount = _plural(gap.inHours, 'hour');
    } else if (gap.inDays < 7) {
      amount = _plural(gap.inDays, 'day');
    } else if (gap.inDays < 30) {
      amount = _plural(gap.inDays ~/ 7, 'week');
    } else if (gap.inDays < 365) {
      amount = _plural(gap.inDays ~/ 30, 'month');
    } else {
      amount = _plural(gap.inDays ~/ 365, 'year');
    }

    return future ? 'in $amount' : '$amount ago';
  }

  /// Turns this into a [Moment] for richer formatting.
  Moment toMoment() => Moment.fromDateTime(this);
}

/// Pads [value] with leading zeros to [width] digits.
String _pad(int value, [int width = 2]) => '$value'.padLeft(width, '0');

/// Joins [count] and [unit], adding an `s` when there's more than one.
String _plural(int count, String unit) =>
    count == 1 ? '1 $unit' : '$count ${unit}s';
