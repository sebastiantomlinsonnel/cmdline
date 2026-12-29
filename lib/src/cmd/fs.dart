import 'dart:io';

import 'package:cmdline/cmdline.dart';

/// Works with files, folders and paths, with nothing to install.
///
/// Every helper is static and runs straight away (synchronously), except
/// [find]. They cover:
///
/// * Checks: [exists], [isFile], [isDirectory], [isLink].
/// * Files: [touch], [copy], [move], [replace], [deleteFile],
///   [tryDeleteFile], [fileLength], [lastModified].
/// * Folders: [createDir], [copyTree], [moveTree], [deleteDir],
///   [tryDeleteDir], [showTree], [find].
/// * Building paths: [join], [joinAll], [split], [normalize], [absolute],
///   [canonicalize], [relative], [setExtension], [withoutExtension].
/// * Parts of paths: [basename], [basenameWithoutExtension], [fileExtension],
///   [dirname], [rootPrefix].
/// * Comparing paths: [equals], [isWithin], [hash], [isAbsolute],
///   [isRelative], [isRootRelative]. See [PathMap] and [PathSet] too.
/// * Addresses: [toUri], [fromUri], [prettyUri].
/// * Places: [pwd], [homeDirectory] and [separator].
///
/// Paths use this system's separator, so the same code works on Windows,
/// Mac and Linux. For another system's paths use [posix], [windows] or [url],
/// and on the web use [Paths]. Helpers that change files throw a [FileError]
/// when they can't do their job.
///
/// ```dart
/// final config = FS.join(FS.homeDirectory, '.my_app', 'config.json');
/// if (!FS.exists(config)) FS.copy('defaults.json', config);
/// ```
///
/// {@category cmd}
/// {@subCategory fileSystem}
class FS {
  const FS._();

  /// Mac and Linux paths, whatever system this runs on.
  ///
  /// ```dart
  /// FS.posix.join('assets', 'logo.png'); // assets/logo.png, on Windows too
  /// ```
  static const Paths posix = Paths.posix;

  /// Windows paths, whatever system this runs on.
  static const Paths windows = Paths.windows;

  /// Web addresses.
  static const Paths url = Paths.url;

  /// This system's paths, which all of the path helpers here use.
  static Paths get context => Paths.platform;

  /// How this system's paths are written.
  static PathStyle get style => Paths.platform.style;

  /// The folder relative paths start from. The same place as [pwd].
  static String get current => Paths.platform.current;

  /// Whether anything (a file, folder or link) is at [path].
  static bool exists(String path) =>
      FileSystemEntity.typeSync(path, followLinks: false) !=
      FileSystemEntityType.notFound;

  /// Whether [path] is a file.
  static bool isFile(String path) => FileSystemEntity.isFileSync(path);

  /// Whether [path] is a folder.
  static bool isDirectory(String path) =>
      FileSystemEntity.isDirectorySync(path);

  /// Whether [path] is a link (shortcut) to another file or folder.
  static bool isLink(String path) => FileSystemEntity.isLinkSync(path);

  /// Creates an empty file at [path], or updates its time if it is there.
  ///
  /// Missing parent folders are created too.
  static void touch(String path) {
    final file = File(path);
    if (file.existsSync()) {
      file.setLastModifiedSync(DateTime.now());

      return;
    }
    file.createSync(recursive: true);
  }

  /// Copies the file at [from] to [to].
  ///
  /// If [to] is a folder, the file keeps its name inside it. Throws a
  /// [FileError] if [from] isn't a file or [to] is already there, unless
  /// [overwrite] is true. Copying a file onto itself does nothing then.
  static void copy(String from, String to, {bool overwrite = false}) {
    if (!isFile(from)) throw FileError('No file to copy', from);

    final target = isDirectory(to) ? FS.join(to, basename(from)) : to;
    if (exists(target)) {
      if (!overwrite) throw FileError('Already exists', target);
      if (FileSystemEntity.identicalSync(from, target)) return;
    }

    Directory(dirname(target)).createSync(recursive: true);
    File(from).copySync(target);
  }

  /// Moves (or renames) the file at [from] to [to].
  ///
  /// If [to] is a folder, the file keeps its name inside it. Moving to another
  /// drive copies the file and then deletes the old one. Throws a [FileError]
  /// if [to] is already there, unless [overwrite] is true. Changing only the
  /// upper and lower case of a name always works.
  static void move(String from, String to, {bool overwrite = false}) {
    if (!isFile(from)) throw FileError('No file to move', from);

    final target = isDirectory(to) ? join(to, basename(from)) : to;
    if (exists(target)) {
      final isSame = FileSystemEntity.identicalSync(from, target);
      if (isSame && basename(from) != basename(target)) {
        File(from).renameSync(target);

        return;
      }
      if (!overwrite) throw FileError('Already exists', target);
      if (isSame) return;
    }

    Directory(dirname(target)).createSync(recursive: true);
    try {
      File(from).renameSync(target);
    } on FileSystemException {
      // Renaming can't cross drives, so copy and delete instead.
      File(from).copySync(target);
      File(from).deleteSync();
    }
  }

  /// Deletes the file at [path].
  ///
  /// Throws a [FileError] if it isn't a file.
  static void deleteFile(String path) {
    if (!isFile(path)) throw FileError('No file to delete', path);
    File(path).deleteSync();
  }

  /// Deletes the file at [path] if there is one.
  ///
  /// Unlike [deleteFile], does nothing when [path] isn't a file.
  static void tryDeleteFile(String path) {
    if (!isFile(path)) return;
    File(path).deleteSync();
  }

  /// Creates the folder at [path], along with any missing parent folders.
  ///
  /// Does nothing if it is already there.
  static void createDir(String path) =>
      Directory(path).createSync(recursive: true);

  /// Deletes the folder at [path] and everything in it.
  ///
  /// Throws a [FileError] if it isn't a folder.
  static void deleteDir(String path) {
    if (!isDirectory(path)) throw FileError('No folder to delete', path);
    Directory(path).deleteSync(recursive: true);
  }

  /// Deletes the folder at [path] and everything in it, if there is one.
  ///
  /// Unlike [deleteDir], does nothing when [path] isn't a folder.
  static void tryDeleteDir(String path) {
    if (!isDirectory(path)) return;
    Directory(path).deleteSync(recursive: true);
  }

  /// Copies everything in the folder [from] into the folder [to].
  ///
  /// [to] is created if it is missing, and sub-folders are copied too. Files
  /// already in [to] cause a [FileError], unless [overwrite] is true, and so
  /// does a missing [from] or copying a folder onto itself. Give [filter] to
  /// copy only some files; it gets each file's path and returns true to copy
  /// it. Links are skipped, and so is [to] when it is inside [from].
  ///
  /// ```dart
  /// FS.copyTree('assets', 'build/assets', filter: (p) => !p.endsWith('.psd'));
  /// ```
  static void copyTree(
    String from,
    String to, {
    bool overwrite = false,
    bool Function(String path)? filter,
  }) {
    if (!isDirectory(from)) throw FileError('No folder to copy', from);
    if (equals(_realPath(from), _realPath(to))) {
      throw FileError("Can't copy a folder onto itself", to);
    }

    _copyEntries(from, to, overwrite: overwrite, filter: filter);
  }

  /// Moves everything in the folder [from] into the folder [to].
  ///
  /// Sub-folders and links are moved too. Files already in [to] cause a
  /// [FileError], unless [overwrite] is true, and so does a missing [from] or
  /// moving a folder into itself. [from] is only deleted once everything has
  /// been moved.
  static void moveTree(String from, String to, {bool overwrite = false}) {
    if (!isDirectory(from)) throw FileError('No folder to move', from);
    final source = _realPath(from);
    final target = _realPath(to);
    if (equals(source, target) || isWithin(source, target)) {
      throw FileError("Can't move a folder into itself", to);
    }

    if (!exists(to) && !isLink(from)) {
      createDir(dirname(absolute(to)));
      try {
        Directory(from).renameSync(to);

        return;
      } on FileSystemException {
        // Renaming can't cross drives, so copy and delete instead.
      }
    }

    _copyEntries(from, to, overwrite: overwrite, withLinks: true);
    deleteDir(from);
  }

  /// Copies what is in [from] into [to], for [copyTree] and [moveTree].
  static void _copyEntries(
    String from,
    String to, {
    required bool overwrite,
    bool withLinks = false,
    bool Function(String path)? filter,
  }) {
    final source = absolute(from);
    final destination = absolute(to);
    // Listed before creating [to], which may be inside [from].
    final entries = Directory(source)
        .listSync(recursive: true, followLinks: false);
    createDir(to);

    for (final entry in entries) {
      final path = entry.path;
      if (equals(destination, path) || isWithin(destination, path)) continue;

      final target = join(to, _below(source, path));
      if (entry is Directory) {
        createDir(target);
      } else if (entry is File && (filter == null || filter(path))) {
        copy(path, target, overwrite: overwrite);
      } else if (entry is Link && withLinks) {
        if (exists(target)) {
          if (!overwrite) throw FileError('Already exists', target);
          FileSystemEntity.isLinkSync(target)
              ? Link(target).deleteSync()
              : File(target).deleteSync();
        }
        Link(target).createSync(entry.targetSync());
      }
    }
  }

  /// The part of [path] after [folder], which it must start with.
  static String _below(String folder, String path) => path.substring(
    // Only a root like C:\ ends with a separator.
    folder.endsWith(separator) ? folder.length : folder.length + 1,
  );

  /// [path] with links followed, as far as it exists.
  static String _realPath(String path) {
    final full = absolute(path);
    var folder = full;
    while (!isDirectory(folder)) {
      final parent = dirname(folder);
      if (parent == folder) return full;
      folder = parent;
    }
    final real = Directory(folder).resolveSymbolicLinksSync();

    return equals(folder, full) ? real : join(real, _below(folder, full));
  }

  /// Replaces [existing] with [replacement] everywhere in the file at [path].
  ///
  /// [existing] can be plain text or a [RegExp]. Gives back how many places
  /// were changed; the file is only written when that is more than 0. Throws
  /// a [FileError] if [path] isn't a file.
  ///
  /// ```dart
  /// FS.replace('pubspec.yaml', RegExp(r'version: .*'), 'version: 2.0.0');
  /// ```
  static int replace(String path, Pattern existing, String replacement) {
    if (!isFile(path)) throw FileError('No file to change', path);

    final file = File(path);
    final text = file.readAsStringSync();
    final count = existing.allMatches(text).length;
    if (count > 0)
      file.writeAsStringSync(text.replaceAll(existing, replacement));

    return count;
  }

  /// The size of the file at [path], in bytes.
  ///
  /// Throws a [FileSystemException] if there is no file there.
  static int fileLength(String path) => File(path).lengthSync();

  /// When the file or folder at [path] was last changed.
  ///
  /// Check [exists] first: for a missing [path] the date means nothing.
  static DateTime lastModified(String path) => FileStat.statSync(path).modified;

  /// Prints the folder at [path] as a tree, with lines from [AnsiTheme].
  ///
  /// Folders are bold in the theme's highlight colour, and the lines use its
  /// border colour. [maxDepth] limits how deep it goes; hidden files (whose
  /// names start with a dot) only show when [showHidden] is true. Folders
  /// that can't be opened show `(no access)`. Throws a [FileError] if [path]
  /// isn't a folder.
  ///
  /// ```dart
  /// FS.showTree('lib', maxDepth: 2);
  /// ```
  ///
  /// prints something like:
  ///
  /// ```text
  /// lib
  /// ├─ src
  /// │  ╰─ cli.dart
  /// ╰─ example.dart
  /// ```
  static void showTree(
    String path, {
    int maxDepth = 8,
    bool showHidden = false,
  }) {
    if (!isDirectory(path)) throw FileError('No folder to show', path);

    final theme = AnsiTheme.current;
    AnsiTheme.say(basename(absolute(path)).bold.foreground(theme.highlight));
    _treeLines(path, '', maxDepth, showHidden).forEach(AnsiTheme.say);
  }

  /// The tree lines for everything inside [path], each starting with [indent].
  static List<String> _treeLines(
    String path,
    String indent,
    int depthLeft,
    bool showHidden,
  ) {
    if (depthLeft <= 0) return const [];

    final theme = AnsiTheme.current;
    final box = theme.box;
    final List<FileSystemEntity> entries;
    try {
      entries = Directory(path).listSync(followLinks: false)
        ..removeWhere((e) => !showHidden && basename(e.path).startsWith('.'))
        ..sort((a, b) => basename(a.path).compareTo(basename(b.path)));
    } on FileSystemException {
      final branch = '$indent${box.bottomLeft}${box.horizontal} ';

      return ['${branch.foreground(theme.border)}${'(no access)'.dim}'];
    }

    final lines = <String>[];
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final isLast = i == entries.length - 1;
      final branch = isLast ? box.bottomLeft : box.teeLeft;
      final name = basename(entry.path);
      final label = entry is Directory
          ? name.bold.foreground(theme.highlight)
          : name;
      lines.add(
        '${'$indent$branch${box.horizontal} '.foreground(theme.border)}$label',
      );

      if (entry is Directory) {
        final nextIndent = '$indent${isLast ? ' ' : box.vertical}  ';
        lines.addAll(
          _treeLines(entry.path, nextIndent, depthLeft - 1, showHidden),
        );
      }
    }

    return lines;
  }

  /// Finds files (or folders) whose names match a wildcard [pattern].
  ///
  /// The pattern can use `*` (any text), `?` (one character) and `[abc]` (one
  /// of these). A pattern without a separator matches just the name, like
  /// `*.dart`. One with a separator matches the path below [workingDirectory],
  /// like `src/*/*.dart`. On Windows the match ignores upper and lower case.
  ///
  /// * [workingDirectory]: where to look. Defaults to [pwd].
  /// * [recursive]: also look inside sub-folders.
  /// * [types]: what to give back. Only files by default.
  /// * [includeHidden]: also look at names that start with a dot.
  ///
  /// Folders that can't be opened are skipped.
  ///
  /// ```dart
  /// await for (final file in FS.find('*.dart', workingDirectory: 'lib')) {
  ///   print(file);
  /// }
  /// final logs = await FS.find('*.log').toList();
  /// ```
  static Stream<String> find(
    String pattern, {
    String? workingDirectory,
    bool recursive = true,
    Set<FileSystemEntityType> types = const {FileSystemEntityType.file},
    bool includeHidden = false,
  }) async* {
    final root = absolute(workingDirectory ?? pwd);
    final matchPath = pattern.contains('/') || pattern.contains(r'\');
    final matcher = globToRegExp(pattern);

    final folders = [root];
    while (folders.isNotEmpty) {
      final folder = folders.removeLast();
      final List<FileSystemEntity> entries;
      try {
        entries = await Directory(folder).list(followLinks: false).toList();
      } on FileSystemException {
        continue;
      }

      for (final entry in entries) {
        final name = basename(entry.path);
        if (!includeHidden && name.startsWith('.')) continue;

        final type = entry is Link
            ? FileSystemEntityType.link
            : entry is Directory
            ? FileSystemEntityType.directory
            : FileSystemEntityType.file;
        if (recursive && type == FileSystemEntityType.directory) {
          folders.add(entry.path);
        }
        if (!types.contains(type)) continue;

        final checked = matchPath
            ? _below(root, entry.path).replaceAll(r'\', '/')
            : name;
        if (matcher.hasMatch(checked)) yield entry.path;
      }
    }
  }

  /// Turns a wildcard pattern like `*.dart` into a [RegExp] that matches it.
  ///
  /// `*` matches any text without a separator, `?` one character and `[...]`
  /// one of a set (`[!...]` for none of a set). Separators in [pattern] can
  /// be `/` or `\`, and the expression expects `/`. Matching ignores case on
  /// Windows. This is what [find] uses.
  ///
  /// ```dart
  /// FS.globToRegExp('*.dart').hasMatch('main.dart'); // true
  /// ```
  static RegExp globToRegExp(String pattern) {
    final out = StringBuffer('^');
    final glob = pattern.replaceAll(r'\', '/');
    for (var i = 0; i < glob.length; i++) {
      final char = glob[i];
      switch (char) {
        case '*':
          out.write('[^/]*');
        case '?':
          out.write('[^/]');
        case '[':
          final end = glob.indexOf(']', i + 1);
          if (end == -1) {
            out.write(r'\[');
          } else {
            var set = glob.substring(i + 1, end);
            if (set.startsWith('!')) set = '^${set.substring(1)}';
            out.write('[${set.replaceAll(r'\', r'\\')}]');
            i = end;
          }
        default:
          out.write(RegExp.escape(char));
      }
    }
    out.write(r'$');

    return RegExp(out.toString(), caseSensitive: !Platform.isWindows);
  }

  /// What goes between folders: `\` on Windows and `/` elsewhere.
  static String get separator => Paths.platform.separator;

  /// Joins up to sixteen path parts with this system's separator.
  ///
  /// Empty parts are skipped, and an absolute part starts the path over, so
  /// `join('a', '/b')` gives `/b`. On Windows, `\b` keeps the drive before it:
  /// `C:\a` and `\b` give `C:\b`. Use [joinAll] for more parts.
  ///
  /// ```dart
  /// FS.join(FS.homeDirectory, '.config', 'app.json'); // C:\Users\me\.config\app.json
  /// ```
  static String join(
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
  ]) => Paths.platform.join(
    first,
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
    sixteenth,
  );

  /// Joins any number of path parts with this system's separator.
  ///
  /// Works like [join], for when the parts are already in a list.
  ///
  /// ```dart
  /// FS.joinAll(['lib', 'src', 'cmd', 'fs.dart']); // lib/src/cmd/fs.dart
  /// ```
  static String joinAll(Iterable<String> parts) =>
      Paths.platform.joinAll(parts);

  /// Splits [path] into its parts, with the root (if any) first.
  ///
  /// ```dart
  /// FS.split('lib/src/cli.dart'); // [lib, src, cli.dart]
  /// FS.split(r'C:\Users\me');     // [C:\, Users, me] on Windows
  /// ```
  static List<String> split(String path) => Paths.platform.split(path);

  /// Cleans up [path]: removes `.`, works out `..` and doubled separators.
  ///
  /// On Windows, `/` is turned into `\`. An empty path gives `.`.
  ///
  /// ```dart
  /// FS.normalize('a/./b/../c'); // a\c on Windows, a/c elsewhere
  /// ```
  static String normalize(String path) => Paths.platform.normalize(path);

  /// One spelling for every way to write [path], good for comparing.
  ///
  /// Like [absolute], but also in lower case on Windows. Links are not
  /// followed.
  static String canonicalize(String path) => Paths.platform.canonicalize(path);

  /// How to get to [path] from the folder [from], which defaults to [pwd].
  ///
  /// Gives the full [path] when there is no way, like from one drive to
  /// another.
  ///
  /// ```dart
  /// FS.relative('lib/a.dart', from: 'test'); // ../lib/a.dart
  /// ```
  static String relative(String path, {String? from}) =>
      Paths.platform.relative(path, from: from);

  /// Whether [child] is somewhere inside the folder [parent].
  ///
  /// A path isn't inside itself. Only looks at the text: the paths don't need
  /// to exist, and links are not followed.
  ///
  /// ```dart
  /// FS.isWithin('lib', 'lib/src/cli.dart'); // true
  /// ```
  static bool isWithin(String parent, String child) =>
      Paths.platform.isWithin(parent, child);

  /// Whether [first] and [second] lead to the same place, like `a` and `./a`.
  ///
  /// Only looks at the text, so links are not followed. Ignores upper and
  /// lower case on Windows.
  static bool equals(String first, String second) =>
      Paths.platform.equals(first, second);

  /// A hash code for [path] that is the same for all paths that are [equals].
  static int hash(String path) => Paths.platform.hash(path);

  /// Whether [path] starts from the top of a drive or the file system.
  ///
  /// `/x` is absolute everywhere, and so are `C:\x` and `\\server\share` on
  /// Windows. `x`, `.\x` and `C:x` are not. See [isRootRelative] too.
  static bool isAbsolute(String path) => Paths.platform.isAbsolute(path);

  /// Whether [path] depends on [pwd]. The opposite of [isAbsolute].
  static bool isRelative(String path) => Paths.platform.isRelative(path);

  /// Whether [path] is like `\x`: at the top of whichever drive is current.
  ///
  /// Only ever true on Windows.
  static bool isRootRelative(String path) =>
      Paths.platform.isRootRelative(path);

  /// The start of [path] that isn't a folder name, like `/` or `C:\`.
  ///
  /// Gives an empty string for a relative path.
  static String rootPrefix(String path) => Paths.platform.rootPrefix(path);

  /// [path] as a full, cleaned-up path, starting from [pwd] if it is relative.
  ///
  /// The path is cleaned up with [normalize]; it doesn't need to exist. Give
  /// more parts to [join] them to [path] first.
  static String absolute(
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
  ]) => Paths.platform.absolute(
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
  );

  /// The last part of [path], like `app.json` from `config/app.json`.
  ///
  /// Trailing separators are ignored, so `a/b/` gives `b`.
  static String basename(String path) => Paths.platform.basename(path);

  /// The last part of [path] without its ending, like `app` from `app.json`.
  static String basenameWithoutExtension(String path) =>
      Paths.platform.basenameWithoutExtension(path);

  /// The ending of [path]'s last part, dot included, like `.json`.
  ///
  /// Gives an empty string when there is none. A name that only starts with a
  /// dot, like `.bashrc`, has no ending. Raise [level] to get more endings at
  /// once: `app.tar.gz` gives `.tar.gz` for level 2.
  static String fileExtension(String path, [int level = 1]) =>
      Paths.platform.fileExtension(path, level);

  /// The same as [fileExtension], under the name the `path` package uses.
  static String extension(String path, [int level = 1]) =>
      Paths.platform.extension(path, level);

  /// [path] without its [fileExtension], like `lib/app` from `lib/app.dart`.
  static String withoutExtension(String path) =>
      Paths.platform.withoutExtension(path);

  /// [path] with its [fileExtension] changed to [extension], dot included.
  ///
  /// ```dart
  /// FS.setExtension('lib/app.dart', '.js'); // lib/app.js
  /// ```
  static String setExtension(String path, String extension) =>
      Paths.platform.setExtension(path, extension);

  /// Everything in [path] before its last part, like `config` from
  /// `config/app.json`.
  ///
  /// Gives `.` when [path] has only one part.
  static String dirname(String path) => Paths.platform.dirname(path);

  /// The path that a `file:` [uri] points to, given as a [Uri] or [String].
  ///
  /// Throws an [ArgumentError] for other addresses, like `https:` ones.
  ///
  /// ```dart
  /// FS.fromUri(Platform.script); // where this script is
  /// ```
  static String fromUri(Object? uri) => Paths.platform.fromUri(uri);

  /// [path] as a [Uri]: a `file:` one if it is absolute, else a relative one.
  static Uri toUri(String path) => Paths.platform.toUri(path);

  /// [uri] in its shortest readable form, for showing to people.
  ///
  /// `file:` addresses become paths, relative to [pwd] if that is shorter.
  /// Other addresses stay as they are.
  static String prettyUri(Object? uri) => Paths.platform.prettyUri(uri);

  /// The user's home folder, like `C:\Users\me` or `/home/me`.
  ///
  /// Read from `USERPROFILE` on Windows and `HOME` elsewhere. Falls back to
  /// [pwd] when that isn't set.
  static String get homeDirectory {
    final env = Platform.environment;
    final home = Platform.isWindows ? env['USERPROFILE'] : env['HOME'];

    return home ?? Directory.current.path;
  }

  /// The folder your app is working in.
  ///
  /// Setting it changes where new [Shell]s start. The folder must exist.
  ///
  /// ```dart
  /// FS.pwd = FS.join(FS.pwd, 'build');
  /// ```
  static String get pwd => Directory.current.path;

  static set pwd(String path) => Directory.current = path;
}
