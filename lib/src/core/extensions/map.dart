/// Helpers for [Map] values that might be null.
///
/// ```dart
/// Map<String, int>? scores;
/// scores.validate();       // {}
/// scores.isNullOrEmpty;    // true
/// ```
extension NullableMapExtensions<K, V> on Map<K, V>? {
  /// Returns this map, or an empty map when it is null.
  Map<K, V> validate() => this ?? <K, V>{};

  /// Whether this map is null or has no entries.
  bool get isNullOrEmpty => this?.isEmpty ?? true;

  /// Whether this map has at least one entry.
  bool get isNotNullOrEmpty => !isNullOrEmpty;
}

/// Filtering, reshaping and merging helpers for [Map].
///
/// None of these change the original map; each gives back a new one.
///
/// ```dart
/// final ages = {'Ann': 31, 'Bob': 17, 'Cat': 45};
/// ages.where((name, age) => age >= 18); // {Ann: 31, Cat: 45}
/// ages.mapValues((age) => age + 1);     // {Ann: 32, Bob: 18, Cat: 46}
/// ages.inverted;                        // {31: Ann, 17: Bob, 45: Cat}
/// ```
extension MapExtensions<K, V> on Map<K, V> {
  /// The value for [key], or [fallback] if the key isn't there.
  ///
  /// Unlike `map[key] ?? fallback`, this still returns a stored null.
  V getOr(K key, V fallback) => containsKey(key) ? this[key] as V : fallback;

  /// The first key whose value equals [value], or null if there isn't one.
  K? keyOf(V value) {
    for (final MapEntry<K, V> entry in entries) {
      if (entry.value == value) return entry.key;
    }

    return null;
  }

  /// A new map with only the entries that pass [test].
  Map<K, V> where(bool Function(K key, V value) test) => {
    for (final MapEntry<K, V> entry in entries)
      if (test(entry.key, entry.value)) entry.key: entry.value,
  };

  /// A new map with only the entries whose key passes [test].
  Map<K, V> whereKey(bool Function(K key) test) => where((key, _) => test(key));

  /// A new map with only the entries whose value passes [test].
  Map<K, V> whereValue(bool Function(V value) test) =>
      where((_, value) => test(value));

  /// A new map with the same keys and each value changed by [convert].
  Map<K, R> mapValues<R>(R Function(V value) convert) => {
    for (final MapEntry<K, V> entry in entries) entry.key: convert(entry.value),
  };

  /// A new map with the same values and each key changed by [convert].
  ///
  /// If two keys convert to the same thing, the later entry wins.
  Map<R, V> mapKeys<R>(R Function(K key) convert) => {
    for (final MapEntry<K, V> entry in entries) convert(entry.key): entry.value,
  };

  /// A new map with keys and values swapped.
  ///
  /// If two keys share a value, the later one wins.
  Map<V, K> get inverted => {
    for (final MapEntry<K, V> entry in entries) entry.value: entry.key,
  };

  /// A new map with the entries of this map and [other] together.
  ///
  /// Where both have the same key, [other]'s value wins.
  Map<K, V> mergedWith(Map<K, V> other) => {...this, ...other};

  /// The entries sorted by key, smallest first.
  ///
  /// Keys must be comparable, like numbers or strings.
  List<MapEntry<K, V>> sortedByKey() => entries.toList()
    ..sort((a, b) => (a.key as Comparable<Object>).compareTo(b.key as Object));
}

/// Helpers for maps whose values can be null.
extension MapNullValueExtensions<K, V extends Object> on Map<K, V?> {
  /// A new map with the null values left out.
  ///
  /// ```dart
  /// {'a': 1, 'b': null}.withoutNulls; // {a: 1}
  /// ```
  Map<K, V> get withoutNulls => {
    for (final MapEntry<K, V?> entry in entries)
      if (entry.value != null) entry.key: entry.value!,
  };
}
