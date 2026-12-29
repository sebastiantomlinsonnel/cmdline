import 'dart:async';
import 'dart:io';

import 'package:cmdline/ansi_constants.dart';
import 'package:cmdline/cmdline.dart';

// Extensions can't have fields, so the spinner's state lives here instead.
Timer? _spinnerTimer;
String? _spinnerLabel;
bool _spinnerLive = false;

/// A simple one-line spinner for [Logger].
///
/// Kept apart from [Logger] because it needs `dart:io`, which isn't
/// available on the web.
///
/// {@category logging}
extension LoggerSpinner on Logger {
  /// Check if there is a currently active spinner
  bool get isSpinning => _spinnerLabel != null;

  /// Shows an animated spinner on the current line until [stopSpinner]
  ///
  /// [frames] picks the animation, like [kSPINNER_LINE] or [kSPINNER_ARC].
  /// When output is piped there's nothing to animate, so only the line from
  /// [stopSpinner] is printed. For a spinner with elapsed time and logging
  /// above it, see `Spinner`.
  void startSpinner(
    String label, {
    Level level = Level.log,
    Duration interval = const Duration(milliseconds: 300),
    List<String> frames = kSPINNER_FRAMES,
  }) {
    _spinnerTimer?.cancel();
    _spinnerTimer = null;
    _spinnerLabel = label;
    _spinnerLive = Terminal.current.supportsAnsi;
    if (!_spinnerLive) return;
    stdout.write(HIDE_CURSOR);

    int frame = 0;
    void draw() {
      final String text = '${frames[frame]} $label';
      stdout.write('${CLEAR_LINE}${Logger.getString(text, level)}');
      frame = (frame + 1) % frames.length;
    }

    draw();
    _spinnerTimer = Timer.periodic(interval, (Timer _) => draw());
  }

  /// Stops the spinner and prints [message] (or the spinner's label) at [level]
  void stopSpinner([String? message, Level level = Level.pass]) {
    final String? label = _spinnerLabel;
    if (label == null) return;
    _spinnerTimer?.cancel();
    _spinnerTimer = null;
    _spinnerLabel = null;
    if (_spinnerLive) stdout.write('$CLEAR_LINE$SHOW_CURSOR');
    // Inside an extension a bare `print` is Dart's own, so name Logger's.
    Logger.print(Logger.getString(message ?? label, level));
  }
}
