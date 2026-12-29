import 'package:cmdline/cmdline_web.dart';

part 'constants.dart';

/// Sends one line to the console.
///
/// Uses Dart's built-in `print`, which works on the web and desktop alike.
/// It has to live outside the class, because inside [Logger] the name
/// `print` means [Logger.print].
// ignore: avoid_print
void _printLine(String line) => print(line);

/// Ultrafast, easy to use, ansi styled logger with complex features
///
/// Works everywhere, including the web. To also save logs to disk, see
/// `LogFile`.
///
/// {@category logging}
class Logger {
  /// Show the timestamp
  bool showTimestampInOutput = true;

  /// Run after every log
  void Function(String message)? onLog;

  /// Whether `verbose` messages are printed. Off by default.
  bool debugMode = false;

  /// Extra places every log line is sent to, like a `LogFile`.
  ///
  /// Empty by default, so logs only go to the console.
  final List<void Function(String line)> listeners = [];

  Logger._();

  final Stopwatch _clock = Stopwatch()..start();
  int _lastLog = 0;

  /// Singleton pattern
  static final Logger instance = Logger._();

  /// Sets up the logger in one go, and gives it back.
  ///
  /// Every setting is set, so anything you leave out goes back to its
  /// default. Log files you've opened with `LogFile` keep working.
  ///
  /// ```dart
  /// Logger.start(debugMode: true, showTimestamp: false);
  /// ```
  static Logger start({
    bool debugMode = false,
    bool showTimestamp = true,
    void Function(String message)? onLog,
  }) {
    instance.debugMode = debugMode;
    instance.showTimestampInOutput = showTimestamp;
    instance.onLog = onLog;
    return instance;
  }

  /// Outputs a log message using [Logger]
  static void print(String message) {
    _printLine(message);
    for (final listener in instance.listeners) {
      listener(message);
    }
    instance.onLog?.call(message);
  }

  /// Get the log for printing
  static String getString(
    dynamic message,
    Level level, {
    bool? showTimestamp,
    String? tag,
  }) {
    final StringBuffer _message = StringBuffer();
    if (showTimestamp ?? Logger.instance.showTimestampInOutput) {
      _message.writeAll([instance._getTimestamp()]);
    }
    tag == null
        ? _message.write(Logger.instance.getStamp(level))
        : _message.write(
            Logger.instance.getStamp(
              level,
              tag.length > _TAG_WIDTH ? tag.substring(0, _TAG_WIDTH) : tag,
            ),
          );
    _message.write(' $message');
    return _message.toString();
  }

  /// Time since the last log, 5 characters wide
  String _sinceLast() {
    final int now = _clock.elapsedMicroseconds;
    final int us = now - _lastLog;
    _lastLog = now;

    if (us < 1000) return '${_threeDigits[us]}μs';
    if (us < 1000000) return '${_threeDigits[us ~/ 1000]}ms';
    if (us < 10000000) {
      final int cs = us ~/ 10000; // hundredths of a second, 100–999
      return '${cs ~/ 100}.${_twoDigits[cs % 100]}s';
    }
    if (us < 100000000) {
      final int ds = us ~/ 100000; // tenths of a second, 100–999
      return '${ds ~/ 10}.${ds % 10}s';
    }
    final int s = us ~/ 1000000;

    return s > 999 ? '>999s' : '${s}s'.padLeft(5);
  }

  String _getTimestamp() {
    final DateTime now = DateTime.now();
    final StringBuffer buf = StringBuffer();
    buf.writeAll([
      '['.foreground(const AnsiColour.grey(10)),
      now.minute
          .toString()
          .padLeft(2, '0')
          .foreground(const AnsiColour.grey(14))
          .bold,
      ':'.foreground(const AnsiColour.grey(14)),
      now.second
          .toString()
          .padLeft(2, '0')
          .foreground(const AnsiColour.grey(14))
          .bold,
      '+'.foreground(const AnsiColour.grey(14)),
      '${_sinceLast()}] '.foreground(const AnsiColour.grey(10)),
    ]);

    return buf.toString();
  }

  /// Width of the longest level name (TRACE / DEBUG), so every tag lines up.
  String getStamp(Level level, [String? tag]) {
    final String name = tag?.toUpperCase() ?? level.name.toUpperCase();
    final String fitted = name.length > _TAG_WIDTH
        ? name.substring(0, _TAG_WIDTH)
        : name;

    return getVerbosityColour(level, '${fitted.padRight(_TAG_WIDTH)}|');
  }

  /// Get the styling for a log message
  String getVerbosityColour(Level level, String data) {
    switch (level) {
      case Level.trace:
        return data.foreground(AnsiPalette.orchid).bold;
      case Level.debug:
        return data.foreground(AnsiPalette.leaf).bold;
      case Level.fail:
        return data.foreground(AnsiPalette.brick).bold;
      case Level.pass:
        return data.foreground(AnsiPalette.sky).bold;
      case Level.warn:
        return data.foreground(AnsiPalette.amber).bold;
      case Level.log:
        return data.foreground(AnsiPalette.snow).bold;
      case Level.dev:
        return data.foreground(AnsiPalette.rose).bold;
      case Level.verbose:
        return data.foreground(AnsiPalette.slate).bold;
    }
  }
}
