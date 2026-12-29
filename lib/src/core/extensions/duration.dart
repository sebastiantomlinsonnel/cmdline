/// Helpers for showing, waiting on and measuring [Duration] values.
///
/// ```dart
/// await 2.seconds.delay;                       // waits 2 seconds
/// const Duration(minutes: 90).toPretty();      // '1h 30m'
/// const Duration(seconds: 3725).toClock();     // '01:02:05'
/// 5.minutes.fromNow;                           // a DateTime 5 minutes ahead
/// ```
extension DurationExtensions on Duration {
  /// Waits for this long.
  ///
  /// ```dart
  /// await const Duration(milliseconds: 250).delay;
  /// ```
  Future<void> get delay => Future<void>.delayed(this);

  /// The time this long after now.
  DateTime get fromNow => DateTime.now().add(this);

  /// The time this long before now.
  DateTime get ago => DateTime.now().subtract(this);

  /// Whether this is exactly zero.
  bool get isZero => this == Duration.zero;

  /// The number of whole weeks.
  int get inWeeks => inDays ~/ DateTime.daysPerWeek;

  /// The length in seconds, including the part after the decimal point.
  ///
  /// ```dart
  /// const Duration(milliseconds: 1500).inSecondsDecimal; // 1.5
  /// ```
  double get inSecondsDecimal =>
      inMicroseconds / Duration.microsecondsPerSecond;

  /// Shows this as a clock, like `01:02:05`.
  ///
  /// Hours are always shown and can go above 24. Negative durations start
  /// with `-`.
  String toClock() {
    final Duration size = abs();
    final String hours = '${size.inHours}'.padLeft(2, '0');
    final String minutes = '${size.inMinutes.remainder(60)}'.padLeft(2, '0');
    final String seconds = '${size.inSeconds.remainder(60)}'.padLeft(2, '0');

    return '${isNegative ? '-' : ''}$hours:$minutes:$seconds';
  }

  /// Shows this as short readable text, like `1h 30m` or `250ms`.
  ///
  /// Only parts that aren't zero are shown, from days down to
  /// milliseconds. Microseconds are only shown when the whole duration is
  /// under a millisecond. Zero gives `0s`; negative durations start
  /// with `-`.
  String toPretty() {
    final Duration size = abs();
    if (size.inMilliseconds == 0) {
      return size.inMicroseconds == 0
          ? '0s'
          : '${isNegative ? '-' : ''}${size.inMicroseconds}µs';
    }

    final Map<String, int> parts = {
      'd': size.inDays,
      'h': size.inHours.remainder(Duration.hoursPerDay),
      'm': size.inMinutes.remainder(Duration.minutesPerHour),
      's': size.inSeconds.remainder(Duration.secondsPerMinute),
      'ms': size.inMilliseconds.remainder(Duration.millisecondsPerSecond),
    };
    final String text = [
      for (final MapEntry<String, int> part in parts.entries)
        if (part.value != 0) '${part.value}${part.key}',
    ].join(' ');

    return '${isNegative ? '-' : ''}$text';
  }
}
