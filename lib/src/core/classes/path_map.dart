import 'dart:collection';

import 'paths.dart';

/// A map with paths as keys, where equal paths share one entry.
///
/// Keys are compared with [Paths.equals], so `a/b` and `a/./b` are the same
/// key. The first spelling is the one that is kept. Relative keys are worked
/// out from the folder that was current when the map was made.
///
/// ```dart
/// final sizes = PathMap<int>()..['lib/a.dart'] = 10;
/// sizes['lib/src/../a.dart']; // 10
/// ```
class PathMap<V> extends MapView<String, V> {
  /// Creates an empty map. [paths] defaults to this system's paths.
  PathMap({Paths? paths}) : super(_create(paths));

  /// Creates a map with everything in [other]; later equal paths win.
  PathMap.of(Map<String, V> other, {Paths? paths})
    : super(_create<V>(paths)..addAll(other));

  static Map<String, V> _create<V>(Paths? paths) {
    final fixed = (paths ?? Paths.platform).pinned;

    return LinkedHashMap(equals: fixed.equals, hashCode: fixed.hash);
  }
}
