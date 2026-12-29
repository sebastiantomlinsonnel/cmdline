/// Small helpers that work on any value.
///
/// Useful for chaining, especially with values that might be null.
///
/// ```dart
/// final port = env['PORT']?.let(int.parse) ?? 8080;
/// final list = <int>[].also((it) => it.add(1));
/// final name = input.takeIf((s) => s.isNotEmpty) ?? 'anonymous';
/// ```
extension ObjectExtensions<T> on T {
  /// Runs [action] with this value and gives back its result.
  R let<R>(R Function(T it) action) => action(this);

  /// Runs [action] with this value and gives back this value.
  ///
  /// Handy for doing something extra in the middle of a chain.
  T also(void Function(T it) action) {
    action(this);

    return this;
  }

  /// This value if it passes [test], otherwise null.
  T? takeIf(bool Function(T it) test) => test(this) ? this : null;

  /// This value if it fails [test], otherwise null.
  T? takeUnless(bool Function(T it) test) => test(this) ? null : this;
}
