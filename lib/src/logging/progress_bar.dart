import 'package:cmdline/ansi_constants.dart';

import '../../cmdline.dart';

/// A progress bar that fills up on one line of the terminal.
///
/// Fill it by setting [value] from 0.0 to 1.0, the same as [bar], and end it
/// with [done] or [failed], which leave a PASS or FAIL line.
///
/// ```dart
/// final bar = ProgressBar('Copying files');
/// for (var i = 0; i < files.length; i++) {
///   await copy(files[i]);
///   bar.value = (i + 1) / files.length;
/// }
/// bar.done('Copied ${files.length} files');
/// ```
///
/// Shows as: `LOG   | Copying files ██████████▍         52%  3s left`
///
/// The time left shows once the bar has run for a second. Don't
/// print anything else while the bar is showing, or it will be split over
/// two lines. When output is piped (no live screen), the bar isn't drawn
/// and only the PASS or FAIL line is printed.
///
/// {@category logging}
class ProgressBar {
  /// The text shown in front of the bar.
  final String label;

  /// How many characters wide the bar is.
  final int width;

  /// The colour of the filled part of the bar.
  final AnsiInk colour;

  /// Whether to show the time left.
  final bool showEta;

  double _value = 0;
  String _lastDrawn = '';
  final Stopwatch _clock = Stopwatch()..start();
  final bool _live = Terminal.current.supportsAnsi;

  /// Creates the bar and shows it straight away, empty.
  ProgressBar(
    this.label, {
    this.width = 30,
    this.colour = const AnsiColour(10),
    this.showEta = true,
  }) {
    // Hide the cursor so it doesn't flicker over the bar.
    if (_live) Terminal.current.write(HIDE_CURSOR);
    _draw();
  }

  /// How full the bar is, from 0.0 (empty) to 1.0 (full).
  ///
  /// Setting it redraws the bar. Values outside 0.0 to 1.0 are clamped.
  double get value => _value;

  set value(double value) {
    _value = value.isNaN ? 0 : value.clamp(0.0, 1.0);
    _draw();
  }

  /// Ends the bar and leaves a PASS line with [message] (or the label).
  void done([String? message]) {
    _clear();
    pass(message ?? label);
  }

  /// Ends the bar and leaves a FAIL line with [message] (or the label).
  void failed([String? message]) {
    _clear();
    fail(message ?? label);
  }

  /// Just the bar itself, [width] characters wide and [fraction] full.
  ///
  /// Use it to put a bar in your own text, like
  /// `print('Disk ${ProgressBar.bar(0.7)} 70%')`.
  static String bar(
    double fraction, {
    int width = 30,
    AnsiInk colour = const AnsiColour(10),
  }) {
    // Count in eighths of a character, so the bar grows smoothly.
    final eighths = (fraction.clamp(0.0, 1.0) * width * 8).round();
    final fullCells = eighths ~/ 8;
    final leftOver = eighths % 8;

    var filled = FULL_BLOCK * fullCells;
    if (leftOver > 0) filled += kBAR_EIGHTHS[leftOver - 1];
    final emptyCells = width - fullCells - (leftOver > 0 ? 1 : 0);

    return '${filled.foreground(colour)}${(LIGHT_SHADE * emptyCells).dim}';
  }

  /// Draws the bar on the current line, if it has changed.
  void _draw() {
    if (!_live) return;
    final percent = '${(_value * 100).round()}%'.padLeft(4);
    final text =
        '$label ${bar(_value, width: width, colour: colour)} '
        '$percent${showEta ? _eta() : ''}';
    if (text == _lastDrawn) return;
    _lastDrawn = text;

    Terminal.current.write('$CLEAR_LINE${Logger.getString(text, Level.log)}');
  }

  /// The time left, like `  3s left`, once known.
  String _eta() {
    final seconds = _clock.elapsedMilliseconds / Duration.millisecondsPerSecond;
    if (seconds < 1 || _value <= 0 || _value >= 1) return '';
    final rate = _value / seconds;
    final left = ((1 - _value) / rate).ceil();
    final time = left >= Duration.secondsPerMinute
        ? '${left ~/ Duration.secondsPerMinute}m ${left % Duration.secondsPerMinute}s'
        : '${left}s';

    return '  ${'$time left'.dim}';
  }

  /// Wipes the bar off the line and shows the cursor again.
  void _clear() {
    if (_live) Terminal.current.write('$CLEAR_LINE$SHOW_CURSOR');
  }
}
