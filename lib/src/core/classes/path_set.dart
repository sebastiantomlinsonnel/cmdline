import 'dart:collection';

import 'paths.dart';

/// A set of paths that holds each path once, however it is written.
///
/// Paths are compared with [Paths.equals], so `a/b` and `a/./b` count as one.
/// The first spelling is the one that is kept. Relative paths are worked out
/// from the folder that was current when the set was made.
///
/// ```dart
/// final seen = PathSet()..add('lib/a.dart');
/// seen.contains('lib/src/../a.dart'); // true
/// ```
class PathSet extends SetBase<String> {
  final Paths _paths;
  final Set<String> _inner;

  /// Creates an empty set. [paths] defaults to this system's paths.
  PathSet({Paths? paths}) : this._((paths ?? Paths.platform).pinned);

  /// Creates a set with every path in [other].
  factory PathSet.of(Iterable<String> other, {Paths? paths}) =>
      PathSet(paths: paths)..addAll(other);

  PathSet._(this._paths)
    : _inner = LinkedHashSet(equals: _paths.equals, hashCode: _paths.hash);

  @override
  int get length => _inner.length;

  @override
  Iterator<String> get iterator => _inner.iterator;

  @override
  bool add(String value) => _inner.add(value);

  @override
  bool contains(Object? element) => _inner.contains(element);

  @override
  String? lookup(Object? element) => _inner.lookup(element);

  @override
  bool remove(Object? value) => _inner.remove(value);

  @override
  void clear() => _inner.clear();

  @override
  Set<String> toSet() => PathSet._(_paths)..addAll(_inner);
}
