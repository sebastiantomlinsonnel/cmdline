import 'dart:math' as math;

import 'path_style.dart';

/// Joins, splits, cleans up and compares paths, without touching any files.
///
/// This is plain Dart with no `dart:io`, so it works everywhere, web included.
/// `FS` has all of these helpers for this system's paths. Use this class for
/// paths from another system, or in web apps:
///
/// * [Paths.platform]: this system's paths (web addresses in a browser).
/// * [Paths.posix], [Paths.windows] and [Paths.url]: always that style.
///
/// ```dart
/// Paths.windows.join('C:', 'Users', 'me');      // C:\Users\me
/// Paths.posix.relative('/a/b', from: '/a/c');   // ../b
/// Paths.url.basename('https://x.com/a/b.png');  // b.png
/// ```
///
/// {@category core}
class Paths {
  /// Mac and Linux paths, whatever system this runs on.
  static const Paths posix = Paths(PathStyle.posix);

  /// Windows paths, whatever system this runs on.
  static const Paths windows = Paths(PathStyle.windows);

  /// Web addresses.
  static const Paths url = Paths(PathStyle.url);

  /// This system's paths, starting from the folder the app is working in.
  ///
  /// In a browser these are web addresses, starting from the page's address.
  static final Paths platform = Paths._platform(_findStyle());

  /// How the paths are written.
  final PathStyle style;

  final String? _current;
  final bool _followsApp;

  /// Creates helpers for paths written in [style].
  ///
  /// [current] is the folder relative paths start from. Without it, relative
  /// paths stay relative.
  ///
  /// ```dart
  /// const server = Paths(PathStyle.posix, current: '/srv/app');
  /// server.absolute('logs'); // /srv/app/logs
  /// ```
  const Paths(this.style, {String? current})
    : _current = current,
      _followsApp = false;

  const Paths._platform(this.style) : _current = null, _followsApp = true;

  static PathStyle _findStyle() {
    if (!Uri.base.isScheme('file')) return PathStyle.url;

    // Only Windows turns the "/" of a file address into "\".
    return Uri(path: 'a/b').toFilePath() == r'a\b'
        ? PathStyle.windows
        : PathStyle.posix;
  }

  /// The folder relative paths start from, or `.` if it isn't known.
  String get current {
    if (!_followsApp) return _current ?? '.';
    if (style == PathStyle.url) return Uri.base.resolve('.').toString();

    return _trimEnd(Uri.base.toFilePath());
  }

  /// A copy that keeps using today's [current] if the app changes folder.
  Paths get pinned => _followsApp ? Paths(style, current: current) : this;

  /// What goes between folders: `\` for Windows and `/` for the rest.
  String get separator => style.separator;

  /// Joins up to sixteen path parts with [separator].
  ///
  /// Works like [joinAll], which takes any number of parts.
  String join(
    String first, [
    String? second,
    String? third,
    String? fourth,
    String? fifth,
    String? sixth,
    String? seventh,
    String? eighth,
    String? ninth,
    String? tenth,
    String? eleventh,
    String? twelfth,
    String? thirteenth,
    String? fourteenth,
    String? fifteenth,
    String? sixteenth,
  ]) => joinAll([
    first,
    ?second,
    ?third,
    ?fourth,
    ?fifth,
    ?sixth,
    ?seventh,
    ?eighth,
    ?ninth,
    ?tenth,
    ?eleventh,
    ?twelfth,
    ?thirteenth,
    ?fourteenth,
    ?fifteenth,
    ?sixteenth,
  ]);

  /// Joins any number of path parts with [separator].
  ///
  /// Empty parts are skipped, and an absolute part starts the path over. A
  /// part that [isRootRelative] keeps the drive or website before it, so on
  /// Windows `C:\a` and `\b` give `C:\b`.
  String joinAll(Iterable<String> parts) {
    var result = '';
    for (final part in parts) {
      if (part.isEmpty) continue;
      if (result.isEmpty) {
        result = part;
      } else if (isRootRelative(part)) {
        result = _replaceAfterRoot(result, part);
      } else if (_rootLength(part) > 0) {
        result = part;
      } else {
        result += _needsSeparator(result) ? '$separator$part' : part;
      }
    }

    return result;
  }

  /// The root of [base] followed by the root-relative [part].
  String _replaceAfterRoot(String base, String part) {
    if (isRootRelative(base)) return part;

    final root = base.substring(0, _rootLength(base, withDrive: true));
    if (root.isEmpty) return part;
    var start = 1;
    while (start < part.length && _isSeparator(part[start])) {
      start++;
    }
    final rest = part.substring(start);

    return _needsSeparator(root) ? '$root$separator$rest' : '$root$rest';
  }

  /// Splits [path] into its parts, with the root (if any) first.
  ///
  /// ```dart
  /// Paths.posix.split('/home/me');     // [/, home, me]
  /// Paths.windows.split(r'C:\a\b');    // [C:\, a, b]
  /// ```
  List<String> split(String path) {
    final root = rootPrefix(path);

    return [if (root.isNotEmpty) root, ..._partsAfter(root, path)];
  }

  /// Cleans up [path]: removes `.`, works out `..` and doubled separators.
  ///
  /// For Windows, `/` is turned into `\`. An empty path gives `.`.
  String normalize(String path) {
    final (root, parts) = _clean(path);

    return _build(root, parts);
  }

  /// One spelling for every way to write [path], good for comparing.
  ///
  /// Like [absolute], but also in lower case for Windows. Use [equals] to
  /// just compare two paths. Links are not followed.
  String canonicalize(String path) {
    final full = absolute(path);

    return style == PathStyle.windows ? full.toLowerCase() : full;
  }

  /// [path] as a full, cleaned-up path, starting from [current].
  ///
  /// Give more parts to [join] them to [path] first.
  String absolute(
    String path, [
    String? second,
    String? third,
    String? fourth,
    String? fifth,
    String? sixth,
    String? seventh,
    String? eighth,
    String? ninth,
    String? tenth,
    String? eleventh,
    String? twelfth,
    String? thirteenth,
    String? fourteenth,
    String? fifteenth,
  ]) => _absolute(
    join(
      path,
      second,
      third,
      fourth,
      fifth,
      sixth,
      seventh,
      eighth,
      ninth,
      tenth,
      eleventh,
      twelfth,
      thirteenth,
      fourteenth,
      fifteenth,
    ),
  );

  String _absolute(String path) {
    if (path.isEmpty) return normalize(current);
    if (_isComplete(path)) return normalize(path);

    final from = current;
    if (!_isDrive(rootPrefix(path))) return normalize(join(from, path));

    // "C:x" means x in the current folder of drive C.
    if (!_isComplete(from)) return normalize(path);
    final drive = path.substring(0, 2);
    final rest = path.substring(2);
    final sameDrive = from.toLowerCase().startsWith(drive.toLowerCase());

    return normalize(sameDrive ? join(from, rest) : '$drive$separator$rest');
  }

  /// How to get to [path] from the folder [from], which defaults to [current].
  ///
  /// Gives the full [path] when there is no way, like from one drive to
  /// another. Throws an [ArgumentError] if that can't be worked out because
  /// [current] isn't known.
  ///
  /// ```dart
  /// Paths.posix.relative('/app/lib/a.dart', from: '/app/test');
  /// // ../lib/a.dart
  /// ```
  String relative(String path, {String? from}) {
    if (from == null && _rootLength(path) == 0) return normalize(path);

    final (root, parts) = _clean(absolute(path));
    final (fromRoot, fromParts) = _clean(absolute(from ?? current));
    if (root.isNotEmpty && !_same(root, fromRoot)) return _build(root, parts);

    var shared = 0;
    while (shared < parts.length &&
        shared < fromParts.length &&
        _same(parts[shared], fromParts[shared])) {
      shared++;
    }

    final climb = fromParts.skip(shared);
    if (!_same(root, fromRoot) || climb.contains('..')) {
      throw ArgumentError.value(path, 'path', 'No known way here from "$from"');
    }

    return _build('', [for (final _ in climb) '..', ...parts.skip(shared)]);
  }

  /// Whether [child] is somewhere inside the folder [parent].
  ///
  /// A path isn't inside itself. Links are not followed.
  ///
  /// ```dart
  /// Paths.posix.isWithin('/app', '/app/lib/a.dart'); // true
  /// Paths.posix.isWithin('/app', '/apple');          // false
  /// ```
  bool isWithin(String parent, String child) {
    final (root, parts) = _clean(canonicalize(parent));
    final (childRoot, childParts) = _clean(canonicalize(child));
    if (root != childRoot || childParts.length <= parts.length) return false;

    for (var i = 0; i < parts.length; i++) {
      if (parts[i] != childParts[i]) return false;
    }

    return childParts[parts.length] != '..';
  }

  /// Whether [first] and [second] lead to the same place.
  ///
  /// Only looks at the text, so links are not followed. Ignores upper and
  /// lower case for Windows.
  bool equals(String first, String second) =>
      first == second || canonicalize(first) == canonicalize(second);

  /// A hash code for [path] that is the same for all paths that are [equals].
  int hash(String path) => canonicalize(path).hashCode;

  /// Whether [path] starts from the top, instead of from [current].
  ///
  /// `/x` counts for every style. For [windows] and [url] it is also
  /// [isRootRelative], as it doesn't name its drive or website. `C:x` depends
  /// on the current folder of drive C, so it isn't absolute.
  bool isAbsolute(String path) {
    final root = rootPrefix(path);

    return root.isNotEmpty && !_isDrive(root);
  }

  /// Whether [path] is absolute and names its drive or website, if it needs one.
  bool _isComplete(String path) => isAbsolute(path) && !isRootRelative(path);

  /// Whether [path] depends on [current]. The opposite of [isAbsolute].
  bool isRelative(String path) => !isAbsolute(path);

  /// Whether [path] starts at the top of an unnamed drive or website.
  ///
  /// That is `\x` or `/x` for [windows] and `/x` for [url]. Never true for
  /// [posix], where `/x` is absolute.
  bool isRootRelative(String path) => switch (style) {
    PathStyle.posix => false,
    PathStyle.windows => _rootLength(path) == 1,
    PathStyle.url => path.startsWith('/'),
  };

  /// The start of [path] that isn't a folder name, like `/` or `C:\`.
  ///
  /// It can also be `\\server\share` or `https://example.com`. Gives an empty
  /// string for a relative path.
  String rootPrefix(String path) => path.substring(0, _rootLength(path));

  /// The last part of [path], like `app.json` from `config/app.json`.
  ///
  /// Trailing separators are ignored, so `a/b/` gives `b`.
  String basename(String path) {
    final trimmed = _trimEnd(path);
    final rootLength = _rootLength(trimmed);
    if (trimmed.length == rootLength) return trimmed;

    return trimmed.substring(math.max(_lastSeparator(trimmed) + 1, rootLength));
  }

  /// The last part of [path] without its ending, like `app` from `app.json`.
  ///
  /// Gives an empty string for just a root, like `/`.
  String basenameWithoutExtension(String path) {
    final name = basename(path);
    if (name.length == _rootLength(name)) return '';

    return name.substring(0, name.length - fileExtension(path).length);
  }

  /// The ending of [path]'s last part, dot included, like `.json`.
  ///
  /// Gives an empty string when there is none. A name that only starts with a
  /// dot, like `.bashrc`, has no ending. Raise [level] to get more endings at
  /// once: `app.tar.gz` gives `.tar.gz` for level 2.
  String fileExtension(String path, [int level = 1]) {
    RangeError.checkNotNegative(level - 1, 'level');
    final trimmed = _trimEnd(path);
    // A root like https://example.com has no ending.
    if (trimmed.length == _rootLength(trimmed)) return '';

    final name = basename(trimmed);
    if (name == '..') return '';

    var start = name.length;
    for (var i = 0; i < level && start > 0; i++) {
      final dot = name.lastIndexOf('.', start - 1);
      if (dot <= 0) break;
      start = dot;
    }

    return name.substring(start);
  }

  /// The same as [fileExtension], under the name the `path` package uses.
  String extension(String path, [int level = 1]) => fileExtension(path, level);

  /// [path] without its [fileExtension], like `lib/app` from `lib/app.dart`.
  String withoutExtension(String path) {
    final trimmed = _trimEnd(path);
    final end = trimmed.length - fileExtension(trimmed).length;

    return path.replaceRange(end, trimmed.length, '');
  }

  /// [path] with its [fileExtension] changed to [extension].
  ///
  /// Include the dot. If [path] has no ending, [extension] is added.
  ///
  /// ```dart
  /// Paths.posix.setExtension('lib/app.dart', '.js'); // lib/app.js
  /// ```
  String setExtension(String path, String extension) =>
      '${withoutExtension(_trimEnd(path))}$extension';

  /// Everything in [path] before its last part, like `config` from
  /// `config/app.json`.
  ///
  /// Gives `.` when [path] has only one part.
  String dirname(String path) {
    final trimmed = _trimEnd(path);
    final rootLength = _rootLength(trimmed);
    if (trimmed.length == rootLength) return trimmed.isEmpty ? '.' : trimmed;

    final last = _lastSeparator(trimmed);
    if (last < rootLength) {
      return rootLength == 0 ? '.' : trimmed.substring(0, rootLength);
    }

    return _trimEnd(trimmed.substring(0, last));
  }

  /// The path that [uri] points to. [uri] can be a [Uri] or a [String].
  ///
  /// Throws an [ArgumentError] if it isn't a `file:` or relative address,
  /// unless this is [url], which takes any address.
  ///
  /// ```dart
  /// Paths.windows.fromUri('file:///C:/My%20Files'); // C:\My Files
  /// ```
  String fromUri(Object? uri) {
    final parsed = _parseUri(uri);
    if (style == PathStyle.url) return parsed.toString();
    if (parsed.hasScheme && !parsed.isScheme('file')) {
      throw ArgumentError.value(uri, 'uri', 'Must be a file: address');
    }

    return parsed.toFilePath(windows: style == PathStyle.windows);
  }

  /// [path] as a [Uri]: a `file:` one if it is absolute, else a relative one.
  ///
  /// ```dart
  /// Paths.posix.toUri('/my files/a.txt'); // file:///my%20files/a.txt
  /// ```
  Uri toUri(String path) {
    if (style == PathStyle.url) {
      return Uri.parse(isRootRelative(path) ? join(current, path) : path);
    }
    // Uri.file doesn't know about the current drive.
    final full = _rootLength(path) > 0 && !_isComplete(path)
        ? absolute(path)
        : path;

    if (full.isEmpty) return Uri();

    // Doubled separators would end up in the address as empty names.
    final root = rootPrefix(full);
    final tidy = _build(root, _partsAfter(root, full).toList());
    final isFolder = _trimEnd(path) != path && _needsSeparator(tidy);

    return Uri.file(
      isFolder ? '$tidy$separator' : tidy,
      windows: style == PathStyle.windows,
    );
  }

  /// [uri] in its shortest readable form, for showing to people.
  ///
  /// `file:` addresses become paths, relative to [current] if that is
  /// shorter. Other addresses stay as they are. [uri] can be a [Uri] or a
  /// [String].
  String prettyUri(Object? uri) {
    final parsed = _parseUri(uri);
    final isWeb = style == PathStyle.url;
    final isFile = parsed.isScheme('file') || !parsed.hasScheme;
    if (isWeb ? parsed.isScheme('file') : !isFile) return parsed.toString();
    if (!isWeb && (parsed.hasQuery || parsed.hasFragment)) {
      return parsed.toString();
    }

    final path = normalize(fromUri(parsed));
    final short = relative(path);

    return split(short).length > split(path).length ? path : short;
  }

  static Uri _parseUri(Object? uri) => switch (uri) {
    final Uri already => already,
    final String text => Uri.parse(text),
    _ => throw ArgumentError.value(uri, 'uri', 'Must be a String or a Uri'),
  };

  /// The names in [path] that come after its [root].
  Iterable<String> _partsAfter(String root, String path) => path
      .substring(root.length)
      .split(style == PathStyle.windows ? RegExp(r'[\\/]') : '/')
      .where((part) => part.isNotEmpty);

  /// The root and names of [path], with `.` and `..` worked out.
  (String, List<String>) _clean(String path) {
    final prefix = rootPrefix(path);
    final root = style == PathStyle.windows
        ? prefix.replaceAll('/', r'\')
        : prefix;
    // There is nothing above the top, but a relative path can climb.
    final canClimb = root.isEmpty || _isDrive(root);

    final parts = <String>[];
    for (final part in _partsAfter(prefix, path)) {
      if (part == '.') continue;
      if (part != '..') {
        parts.add(part);
      } else if (parts.isNotEmpty && parts.last != '..') {
        parts.removeLast();
      } else if (canClimb) {
        parts.add('..');
      }
    }

    return (root, parts);
  }

  /// Puts a path back together from its [root] and names.
  String _build(String root, List<String> parts) {
    final body = parts.join(separator);
    if (root.isEmpty) return body.isEmpty ? '.' : body;
    final addSeparator =
        body.isNotEmpty && !_isDrive(root) && _needsSeparator(root);

    return addSeparator ? '$root$separator$body' : '$root$body';
  }

  /// Whether [first] and [second] are the same name in this [style].
  bool _same(String first, String second) => style == PathStyle.windows
      ? first.toLowerCase() == second.toLowerCase()
      : first == second;

  /// Whether a separator has to go between [path] and the next part.
  bool _needsSeparator(String path) {
    if (!_isSeparator(path[path.length - 1])) return true;

    // The slashes in "file://" belong to the scheme.
    return style == PathStyle.url &&
        path.endsWith('://') &&
        _rootLength(path) == path.length;
  }

  bool _isSeparator(String char) =>
      char == '/' || (style == PathStyle.windows && char == r'\');

  /// Whether [text] is a bare drive like `C:`.
  bool _isDrive(String text) =>
      style == PathStyle.windows &&
      text.length == 2 &&
      _drivePattern.hasMatch(text);

  static final RegExp _drivePattern = RegExp('^[a-zA-Z]:');

  /// Where the last separator in [path] is, or -1 if there is none.
  int _lastSeparator(String path) {
    final slash = path.lastIndexOf('/');
    if (style != PathStyle.windows) return slash;

    return math.max(slash, path.lastIndexOf(r'\'));
  }

  /// [path] without separators at the end, keeping the root itself.
  String _trimEnd(String path) {
    final rootLength = _rootLength(path);
    var end = path.length;
    while (end > rootLength && _isSeparator(path[end - 1])) {
      end--;
    }

    return path.substring(0, end);
  }

  /// How long the root at the start of [path] is, or 0 if it has none.
  ///
  /// With [withDrive], the drive in `file:///C:/x` counts as part of the root.
  int _rootLength(String path, {bool withDrive = false}) {
    if (path.isEmpty) return 0;

    return switch (style) {
      PathStyle.posix => path.startsWith('/') ? 1 : 0,
      PathStyle.windows => _windowsRootLength(path),
      PathStyle.url => _urlRootLength(path, withDrive: withDrive),
    };
  }

  /// The root is `C:\`, `C:`, `\` or `\\server\share`.
  int _windowsRootLength(String path) {
    if (_drivePattern.hasMatch(path)) {
      const driveLength = 2;
      final hasSlash =
          path.length > driveLength && _isSeparator(path[driveLength]);

      return hasSlash ? driveLength + 1 : driveLength;
    }
    if (!_isSeparator(path[0])) return 0;
    if (path.length == 1 || !_isSeparator(path[1])) return 1;

    // A network path: \\server\share is the root.
    var at = 2;
    for (var names = 0; names < 2; names++) {
      while (at < path.length && !_isSeparator(path[at])) {
        at++;
      }
      if (names == 0 && at < path.length) at++;
    }

    return at;
  }

  static final RegExp _urlRoot = RegExp('^[^/:]+:(?://)?[^/]*');
  static final RegExp _urlDriveRoot = RegExp(
    '^file:///[a-z](?::|%3a)(?=/|\$)',
    caseSensitive: false,
  );

  /// The root is `https://example.com`, `package:name` or `/`.
  static int _urlRootLength(String path, {required bool withDrive}) {
    if (path.startsWith('/')) return 1;
    final drive = withDrive ? _urlDriveRoot.firstMatch(path) : null;

    return (drive ?? _urlRoot.firstMatch(path))?.end ?? 0;
  }
}
