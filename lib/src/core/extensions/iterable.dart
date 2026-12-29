import 'dart:math' as math;

import '../helpers/strings.dart';

/// Searching, grouping, sorting and slicing helpers for any [Iterable].
///
/// The names are picked so they don't clash with `package:collection`, so
/// you can import both without "ambiguous extension" errors.
///
/// ```dart
/// final words = ['apple', 'avocado', 'banana', 'cherry'];
/// words.find((w) => w.startsWith('b'));   // 'banana'
/// words.groupBy((w) => w[0]);             // {a: [apple, avocado], ...}
/// words.chunked(2);                       // [[apple, avocado], [banana, cherry]]
/// words.orderBy((w) => w.length);         // shortest first
/// ['a', 'b', 'c'].toSentence();           // 'a, b and c'
/// ```
extension IterableExtensions<T> on Iterable<T> {
  /// The first element that passes [test], or null if none do.
  T? find(bool Function(T element) test) {
    for (final T element in this) {
      if (test(element)) return element;
    }

    return null;
  }

  /// The last element that passes [test], or null if none do.
  T? findLast(bool Function(T element) test) {
    T? found;
    for (final T element in this) {
      if (test(element)) found = element;
    }

    return found;
  }

  /// How many elements pass [test].
  int countWhere(bool Function(T element) test) {
    var count = 0;
    for (final T element in this) {
      if (test(element)) count++;
    }

    return count;
  }

  /// Whether no element passes [test].
  ///
  /// The opposite of [any]. Gives `true` for an empty iterable.
  bool noneMatch(bool Function(T element) test) => !any(test);

  /// Whether any element shows up more than once.
  bool get hasDuplicates => toSet().length != length;

  /// Keeps only the first element for each [key], in the original order.
  ///
  /// ```dart
  /// users.distinctBy((u) => u.email);
  /// ```
  List<T> distinctBy<K>(K Function(T element) key) {
    final Set<K> seen = {};

    return [
      for (final T element in this)
        if (seen.add(key(element))) element,
    ];
  }

  /// Puts the elements into lists, one list per [key].
  ///
  /// ```dart
  /// ['one', 'two', 'three'].groupBy((s) => s.length);
  /// // {3: [one, two], 5: [three]}
  /// ```
  Map<K, List<T>> groupBy<K>(K Function(T element) key) {
    final Map<K, List<T>> groups = {};
    for (final T element in this) {
      (groups[key(element)] ??= []).add(element);
    }

    return groups;
  }

  /// Makes a map from [key] to element.
  ///
  /// If two elements share a key, the later one wins.
  ///
  /// ```dart
  /// users.associateBy((u) => u.id)[42]; // the user with id 42
  /// ```
  Map<K, T> associateBy<K>(K Function(T element) key) => {
    for (final T element in this) key(element): element,
  };

  /// Counts how many times each element appears.
  ///
  /// ```dart
  /// ['a', 'b', 'a'].frequencies; // {a: 2, b: 1}
  /// ```
  Map<T, int> get frequencies {
    final Map<T, int> counts = {};
    for (final T element in this) {
      counts[element] = (counts[element] ?? 0) + 1;
    }

    return counts;
  }

  /// Splits the elements into lists of [size].
  ///
  /// The last list is shorter if there aren't enough elements left. Throws
  /// an [ArgumentError] if [size] is less than 1.
  ///
  /// ```dart
  /// [1, 2, 3, 4, 5].chunked(2); // [[1, 2], [3, 4], [5]]
  /// ```
  List<List<T>> chunked(int size) {
    if (size < 1) throw ArgumentError.value(size, 'size', 'must be at least 1');

    final List<T> all = toList();

    return [
      for (var start = 0; start < all.length; start += size)
        all.sublist(start, math.min(start + size, all.length)),
    ];
  }

  /// Splits the elements into those that pass [test] and those that don't.
  ///
  /// ```dart
  /// final (evens, odds) = [1, 2, 3, 4].partition((n) => n.isEven);
  /// ```
  (List<T>, List<T>) partition(bool Function(T element) test) {
    final List<T> passed = [];
    final List<T> failed = [];
    for (final T element in this) {
      (test(element) ? passed : failed).add(element);
    }

    return (passed, failed);
  }

  /// A sorted copy, smallest [key] first.
  ///
  /// The original is left alone.
  ///
  /// ```dart
  /// files.orderBy((f) => f.lengthSync());
  /// ```
  List<T> orderBy(Comparable<Object> Function(T element) key) =>
      toList()..sort((a, b) => key(a).compareTo(key(b)));

  /// A sorted copy, largest [key] first.
  ///
  /// The original is left alone.
  List<T> orderByDescending(Comparable<Object> Function(T element) key) =>
      toList()..sort((a, b) => key(b).compareTo(key(a)));

  /// The element with the largest [key], or null if empty.
  ///
  /// If several share the largest key, the first one wins.
  T? largestBy(Comparable<Object> Function(T element) key) =>
      _extremeBy(key, (comparison) => comparison > 0);

  /// The element with the smallest [key], or null if empty.
  ///
  /// If several share the smallest key, the first one wins.
  T? smallestBy(Comparable<Object> Function(T element) key) =>
      _extremeBy(key, (comparison) => comparison < 0);

  /// Finds the element whose key [beats] every other key.
  T? _extremeBy(
    Comparable<Object> Function(T element) key,
    bool Function(int comparison) beats,
  ) {
    final Iterator<T> iterator = this.iterator;
    if (!iterator.moveNext()) return null;

    T best = iterator.current;
    Comparable<Object> bestKey = key(best);
    while (iterator.moveNext()) {
      final T candidate = iterator.current;
      final Comparable<Object> candidateKey = key(candidate);
      if (beats(candidateKey.compareTo(bestKey))) {
        best = candidate;
        bestKey = candidateKey;
      }
    }

    return best;
  }

  /// The last [count] elements.
  ///
  /// Gives all of them if there are fewer than [count].
  List<T> takeLast(int count) {
    final List<T> all = toList();

    return all.sublist(math.max(0, all.length - count));
  }

  /// Everything except the last [count] elements.
  ///
  /// Gives an empty list if there are fewer than [count].
  List<T> skipLast(int count) {
    final List<T> all = toList();

    return all.sublist(0, math.max(0, all.length - count));
  }

  /// Puts [separator] between every pair of elements.
  ///
  /// ```dart
  /// [1, 2, 3].intersperse(0); // [1, 0, 2, 0, 3]
  /// ```
  List<T> intersperse(T separator) {
    final List<T> result = [];
    for (final T element in this) {
      if (result.isNotEmpty) result.add(separator);
      result.add(element);
    }

    return result;
  }

  /// A random element, or null if empty.
  ///
  /// Pass your own [random] to get repeatable results.
  T? randomItem([math.Random? random]) {
    if (isEmpty) return null;

    return elementAt((random ?? math.Random()).nextInt(length));
  }

  /// Joins the elements into a readable list, like `a, b and c`.
  ///
  /// Pass [last] to use another word before the final element, such as
  /// `' or '`.
  String toSentence({String separator = ', ', String last = ' and '}) =>
      Strings.conjuctionJoin(
        [for (final T element in this) '$element'],
        separator: separator,
        last: last,
      );
}

/// Totals and averages for lists of numbers.
///
/// Named so they don't clash with `package:collection`'s `sum`, `average`,
/// `max` and `min`.
///
/// ```dart
/// [3, 1, 2].total;   // 6
/// [3, 1, 2].mean;    // 2.0
/// [3, 1, 2].highest; // 3
/// [3, 1, 4].median;  // 3.0
/// ```
extension IterableNumExtensions<T extends num> on Iterable<T> {
  /// All the numbers added together.
  ///
  /// Gives `0` for an empty iterable.
  num get total => fold<num>(0, (sum, value) => sum + value);

  /// The average, or null if empty.
  double? get mean => isEmpty ? null : total / length;

  /// The largest number, or null if empty.
  T? get highest => isEmpty ? null : reduce((a, b) => a >= b ? a : b);

  /// The smallest number, or null if empty.
  T? get lowest => isEmpty ? null : reduce((a, b) => a <= b ? a : b);

  /// The middle number once sorted, or null if empty.
  ///
  /// With an even count, it's the average of the two middle numbers.
  double? get median {
    if (isEmpty) return null;

    final List<T> sorted = toList()..sort();
    final int middle = sorted.length ~/ 2;

    return sorted.length.isOdd
        ? sorted[middle].toDouble()
        : (sorted[middle - 1] + sorted[middle]) / 2;
  }
}

/// Totals for lists of whole numbers.
extension IterableIntExtensions on Iterable<int> {
  /// All the numbers added together, as an [int].
  ///
  /// Gives `0` for an empty iterable.
  int get total => fold(0, (sum, value) => sum + value);
}

/// Totals for lists of decimal numbers.
extension IterableDoubleExtensions on Iterable<double> {
  /// All the numbers added together, as a [double].
  ///
  /// Gives `0.0` for an empty iterable.
  double get total => fold(0.0, (sum, value) => sum + value);
}
