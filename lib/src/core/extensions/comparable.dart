/// Readable comparisons for anything [Comparable].
///
/// Works with [String], [DateTime], [Duration], and your own comparable
/// classes. Numbers already have `clamp`, `<` and `>`.
///
/// ```dart
/// deadline.isGreaterThan(DateTime.now());
/// timeout.coerceIn(Duration.zero, const Duration(minutes: 1));
/// 'b'.isLessThan('c'); // true
/// ```
extension ComparableExtensions<T extends Comparable<T>> on T {
  /// Whether this comes after [other].
  bool isGreaterThan(T other) => compareTo(other) > 0;

  /// Whether this comes before [other].
  bool isLessThan(T other) => compareTo(other) < 0;

  /// This value, but no smaller than [minimum].
  T coerceAtLeast(T minimum) => isLessThan(minimum) ? minimum : this;

  /// This value, but no larger than [maximum].
  T coerceAtMost(T maximum) => isGreaterThan(maximum) ? maximum : this;

  /// This value, kept between [minimum] and [maximum].
  ///
  /// Throws an [ArgumentError] if [minimum] is greater than [maximum].
  T coerceIn(T minimum, T maximum) {
    if (minimum.isGreaterThan(maximum)) {
      throw ArgumentError(
        'minimum ($minimum) is greater than maximum ($maximum)',
      );
    }

    return coerceAtLeast(minimum).coerceAtMost(maximum);
  }
}
