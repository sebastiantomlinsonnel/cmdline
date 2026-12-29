import 'dart:async';

/// Helpers for handling failures, slowness and timing of a [Future].
///
/// ```dart
/// final config = await loadConfig().orNull();
/// final reply = await ping().timeoutOrNull(const Duration(seconds: 2));
/// final (data, took) = await download().timed();
/// ```
extension FutureExtensions<T> on Future<T> {
  /// Gives back null instead of failing.
  ///
  /// Any error is swallowed, so only use this when you really don't care
  /// why it failed.
  Future<T?> orNull() async {
    try {
      return await this;
    } catch (_) {
      return null;
    }
  }

  /// Gives back [fallback] instead of failing.
  ///
  /// Any error is swallowed, so only use this when you really don't care
  /// why it failed.
  Future<T> orElse(T fallback) async {
    try {
      return await this;
    } catch (_) {
      return fallback;
    }
  }

  /// Gives back null if this takes longer than [limit].
  ///
  /// The work itself isn't stopped; its result is just ignored.
  Future<T?> timeoutOrNull(Duration limit) =>
      then<T?>((value) => value).timeout(limit, onTimeout: () => null);

  /// Gives back the result together with how long it took.
  ///
  /// The time is measured from when you call this, so call it straight
  /// away for an accurate number.
  ///
  /// ```dart
  /// final (files, took) = await scan().timed();
  /// print('Scanned ${files.length} files in ${took.toPretty()}');
  /// ```
  Future<(T, Duration)> timed() async {
    final Stopwatch stopwatch = Stopwatch()..start();
    final T value = await this;

    return (value, stopwatch.elapsed);
  }
}
