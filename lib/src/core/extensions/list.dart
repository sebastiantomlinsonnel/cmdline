/// Extensions on nullable [Iterable] for safe access, indexed iteration,
/// and aggregate calculations.
///
/// All methods are null-safe — if the iterable is `null`, you get sensible
/// defaults (empty list, zero sum, etc.) instead of a crash.
///
/// ```dart
/// List<int>? scores;
/// scores.validate();                  // []
/// [1, 3, 7].sumBy((n) => n);         // 11
/// [10, 20, 30].averageBy((n) => n);  // 20.0
/// ```
extension ListExtensions<T> on Iterable<T>? {
  /// Returns this iterable as a [List], or an empty list if `null`.
  ///
  /// This is your go-to null-safety net for list parameters. Note: this
  /// creates a new list each time, so don't use it to "clear" an existing one.
  List<T> validate() {
    if (this == null) {
      return [];
    } else {
      return this!.toList();
    }
  }

  /// Like [forEach], but the callback also receives the current [index].
  ///
  /// ```dart
  /// ['a', 'b', 'c'].forEachIndexed((element, index) {
  ///   print('$index: $element'); // 0: a, 1: b, 2: c
  /// });
  /// ```
  void forEachIndexed(void Function(T element, int index) action) {
    var index = 0;
    for (final element in this!) {
      action(element!, index++);
    }
  }

  /// Example:
  /// ```dart
  /// [1, 3, 7].sumBy((n) => n);                 // 11
  /// ['hello', 'world'].sumBy((s) => s.length); // 10
  /// ```
  int sumBy(int Function(T) selector) {
    return validate().map(selector).fold(0, (prev, curr) => prev + curr);
  }

  /// Example:
  /// ```dart
  /// [1.5, 2.5].sumByDouble((d) => 0.5 * d); // 2.0
  /// ```
  double sumByDouble(num Function(T) selector) {
    return validate().map(selector).fold(0.0, (prev, curr) => prev + curr);
  }

  /// Example:
  /// ```dart
  /// [1, 2, 3].averageBy((n) => n);               // 2.0
  /// ['cat', 'horse'].averageBy((s) => s.length); // 4.0
  /// ```
  double? averageBy(num Function(T) selector) {
    if (validate().isEmpty) {
      return null;
    }

    return sumByDouble(selector) / this!.length;
  }
}

/// Helpers that rearrange or edit a [List] in place.
///
/// ```dart
/// final items = ['a', 'b', 'c'];
/// items.swap(0, 2);   // [c, b, a]
/// items.move(0, 2);   // [b, a, c]
/// items.rotated(1);   // a new list: [a, c, b]
/// ```
extension ListEditExtensions<T> on List<T> {
  /// Swaps the elements at [first] and [second].
  void swap(int first, int second) {
    final T temp = this[first];
    this[first] = this[second];
    this[second] = temp;
  }

  /// Moves the element at [from] so it ends up at [to].
  ///
  /// The elements in between shift over to make room.
  void move(int from, int to) => insert(to, removeAt(from));

  /// Adds [element] only if the list doesn't already have it.
  ///
  /// Gives back whether it was added.
  bool addIfAbsent(T element) {
    if (contains(element)) return false;
    add(element);

    return true;
  }

  /// Removes the first element that passes [test].
  ///
  /// Gives back whether something was removed.
  bool removeFirstWhere(bool Function(T element) test) {
    final int index = indexWhere(test);
    if (index == -1) return false;
    removeAt(index);

    return true;
  }

  /// A new list shifted left by [steps], with the front wrapping round.
  ///
  /// Negative [steps] shift right instead.
  ///
  /// ```dart
  /// [1, 2, 3, 4].rotated(1);  // [2, 3, 4, 1]
  /// [1, 2, 3, 4].rotated(-1); // [4, 1, 2, 3]
  /// ```
  List<T> rotated(int steps) {
    if (isEmpty) return [];
    final int start = steps % length;

    return [...sublist(start), ...sublist(0, start)];
  }

  /// Returns `true` if the list has any of the [elements]
  ///
  /// Takes [elements].
  ///
  /// Returns `true` if the condition holds, `false` otherwise.
  ///
  /// ```
  /// final containsAny = containsAny(elements);
  /// ```
  bool containsAny(List<T> elements) {
    for (final T element in elements) {
      if (contains(element)) return true;
    }
    return false;
  }
}
