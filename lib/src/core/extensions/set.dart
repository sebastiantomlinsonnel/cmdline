/// Helpers for comparing and updating [Set] values.
///
/// ```dart
/// final selected = {'a', 'b'};
/// selected.toggle('b');                 // false, 'b' was removed
/// {'a'}.isSubsetOf({'a', 'b'});         // true
/// ```
extension SetExtensions<T> on Set<T> {
  /// Adds [element] if it's missing, or removes it if it's there.
  ///
  /// Gives back whether [element] is in the set afterwards.
  bool toggle(T element) {
    if (remove(element)) return false;
    add(element);

    return true;
  }

  /// Whether every element of this set is also in [other].
  bool isSubsetOf(Set<T> other) => other.containsAll(this);

  /// Whether this set has every element of [other].
  bool isSupersetOf(Set<T> other) => containsAll(other);

  /// Whether this set and [other] share no elements.
  bool isDisjointFrom(Set<T> other) => !any(other.contains);
}
