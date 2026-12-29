/// Helpers for checking and building [Uri] values.
///
/// ```dart
/// final api = Uri.parse('https://example.com/v1');
/// api.appendPath(['users', '42']);           // https://example.com/v1/users/42
/// api.withQueryParameter('page', '2');      // https://example.com/v1?page=2
/// api.isSecure;                             // true
/// ```
extension UriExtensions on Uri {
  /// Whether this is an `http` or `https` address.
  bool get isHttp => scheme == 'http' || scheme == 'https';

  /// Whether this uses an encrypted scheme (`https` or `wss`).
  bool get isSecure => scheme == 'https' || scheme == 'wss';

  /// The last non-empty part of the path, or null if there isn't one.
  ///
  /// ```dart
  /// Uri.parse('https://x.com/a/b/').lastSegment; // 'b'
  /// ```
  String? get lastSegment {
    final List<String> parts = pathSegments
        .where((part) => part.isNotEmpty)
        .toList();

    return parts.isEmpty ? null : parts.last;
  }

  /// A copy with [segments] added to the end of the path.
  Uri appendPath(List<String> segments) => replace(
    pathSegments: [
      ...pathSegments.where((part) => part.isNotEmpty),
      ...segments,
    ],
  );

  /// A copy with the query parameter [key] set to [value].
  ///
  /// Replaces any values [key] already had and keeps the other parameters.
  Uri withQueryParameter(String key, String value) => replace(
    queryParameters: {
      ...queryParametersAll,
      key: [value],
    },
  );

  /// A copy without the query parameter [key].
  Uri withoutQueryParameter(String key) {
    final Map<String, List<String>> remaining = {...queryParametersAll}
      ..remove(key);
    if (remaining.isNotEmpty) return replace(queryParameters: remaining);

    // replace() can't remove a query, so build the address again without it.
    return Uri(
      scheme: scheme,
      userInfo: hasAuthority ? userInfo : null,
      host: hasAuthority ? host : null,
      port: hasPort ? port : null,
      path: path,
      fragment: hasFragment ? fragment : null,
    );
  }
}
