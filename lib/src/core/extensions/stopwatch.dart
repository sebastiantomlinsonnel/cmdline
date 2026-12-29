import 'duration.dart';

/// Helpers for timing work with a [Stopwatch].
///
/// ```dart
/// final watch = Stopwatch()..start();
/// await build();
/// print('Build: ${watch.lap().toPretty()}');
/// await test();
/// print('Tests: ${watch.elapsedPretty}');
/// ```
extension StopwatchExtensions on Stopwatch {
  /// Gives back the time so far and starts counting again from zero.
  ///
  /// Keeps running if it was running.
  Duration lap() {
    final Duration time = elapsed;
    reset();

    return time;
  }

  /// The time so far as short readable text, like `1s 250ms`.
  String get elapsedPretty => elapsed.toPretty();
}
