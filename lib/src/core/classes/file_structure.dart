import 'dart:io';

import 'package:cmdline/ansi.dart';
import 'package:cmdline/src/cmd/fs.dart';
import 'package:cmdline/src/cmd/types/file_error.dart';
import 'package:cmdline/src/core/extensions/string.dart';
import 'package:cmdline/src/logging/logging.dart';

/// A set of folders that should exist inside a [root] folder.
///
/// Describe them once, then:
///
/// * [create] makes whatever is missing, and leaves the rest alone.
/// * [missing] and [isComplete] say what isn't there yet.
/// * [check] finds problems, like bad names, without changing anything.
/// * [extras] finds folders that are there but aren't described.
/// * [path] gives the full path of a folder in the structure.
/// * [showTree] prints the structure, marking what is missing.
///
/// ```dart
/// final structure = FolderStructure(
///   Directory('my_app'),
///   folders: const [
///     Folder('assets', [Folder('images'), Folder('fonts')]),
///     Folder('logs'),
///   ],
/// );
/// structure.create();
/// structure.path('assets/images'); // my_app/assets/images
/// ```
///
/// makes sure these exist:
///
/// ```text
/// my_app
/// ├─ assets
/// │  ├─ images
/// │  ╰─ fonts
/// ╰─ logs
/// ```
///
/// {@category core}
class FolderStructure {
  /// The folder that all of the [folders] go in.
  final Directory root;

  /// The folders directly inside [root], each with its own sub-folders.
  final List<Folder> folders;

  /// Describes the [folders] inside [root], without creating anything yet.
  const FolderStructure(this.root, {this.folders = const []});

  /// Describes the folders that are already inside [root].
  ///
  /// Names that start with a dot are only included when [includeHidden] is
  /// true. Files and links are skipped, and folders that can't be opened count
  /// as empty. Throws a [FileError] if [root] isn't a folder.
  ///
  /// ```dart
  /// // The same folders, in another place.
  /// final old = FolderStructure.fromDirectory(Directory('old_app'));
  /// FolderStructure(Directory('new_app'), folders: old.folders).create();
  /// ```
  factory FolderStructure.fromDirectory(
    Directory root, {
    bool includeHidden = false,
  }) {
    if (!FS.isDirectory(root.path)) {
      throw FileError('No folder to read', root.path);
    }

    List<Folder> read(String folder) => [
      for (final path in _foldersIn(folder))
        if (includeHidden || !_isHidden(path))
          Folder(FS.basename(path), read(path)),
    ];

    return FolderStructure(root, folders: read(root.path));
  }

  /// Creates [root] and all of the [folders] that are missing.
  ///
  /// Gives back the paths that were created, parents first. Folders that are
  /// already there, and everything in them, are left alone.
  ///
  /// Everything is checked first, so if [check] finds a problem, the first one
  /// is thrown as a [FileError] and nothing is created. Throws a
  /// [FileSystemException] if the system refuses along the way, like when the
  /// disk is full; what was created before that is kept.
  List<String> create() {
    final problems = check();
    if (problems.isNotEmpty) throw problems.first;

    final created = missing();
    for (final path in created) {
      Directory(path).createSync(recursive: true);
      verbose('Created $path');
    }

    return created;
  }

  /// The paths that aren't there yet, parents first, starting with [root].
  ///
  /// These are the ones [create] would add.
  List<String> missing() => [
    for (final path in [_rootPath, ..._walk(_rootPath, folders)])
      if (!FS.isDirectory(path)) path,
  ];

  /// Whether [root] and all of the [folders] are there.
  bool get isComplete => missing().isEmpty;

  /// Everything that would stop [create] from working, without changing
  /// anything.
  ///
  /// Finds names this system doesn't allow, names used twice in one folder,
  /// and files that are where a folder should be. Empty when all is well;
  /// missing folders are not problems.
  ///
  /// Upper and lower case count as the same name on Windows and Mac.
  List<FileError> check() => [
    ?_rootProblem(),
    ..._problemsIn(_rootPath, folders),
  ];

  /// The folders inside [root] that aren't in the structure.
  ///
  /// Only looks inside folders that are in the structure. A folder that isn't
  /// is listed once, without what is in it. Names that start with a dot are
  /// only listed when [includeHidden] is true. Files and links are ignored,
  /// and folders that can't be opened are skipped. Nothing is deleted.
  List<String> extras({bool includeHidden = false}) {
    final found = <String>[];

    void look(String parent, List<Folder> expected) {
      final byName = {
        for (final folder in expected) _nameKey(folder.name): folder,
      };
      for (final path in _foldersIn(parent)) {
        final folder = byName[_nameKey(FS.basename(path))];
        if (folder != null) {
          look(path, folder.subFolders);
        } else if (includeHidden || !_isHidden(path)) {
          found.add(path);
        }
      }
    }

    look(_rootPath, folders);

    return found;
  }

  /// The full path of the folder at [relative], a path below [root].
  ///
  /// It doesn't have to exist yet, but it must be in the structure: a typing
  /// mistake throws a [FileError] instead of giving a wrong path.
  ///
  /// ```dart
  /// structure.path('assets/images'); // my_app/assets/images
  /// structure.path('assets/imgaes'); // throws a FileError
  /// ```
  String path(String relative) {
    var current = _rootPath;
    var inside = folders;
    for (final part in FS.split(FS.normalize(relative))) {
      if (part == '.') continue;

      final key = _nameKey(part);
      final folder = inside.where((f) => _nameKey(f.name) == key).firstOrNull;
      if (folder == null) throw FileError('Not in the structure', relative);

      current = FS.join(current, folder.name);
      inside = folder.subFolders;
    }

    return current;
  }

  /// The structure as a tree, with lines and colours from [AnsiTheme].
  ///
  /// Marks what isn't there with `(missing)`, and what can't be created
  /// because a file has its name with `(blocked)`.
  String tree() {
    final theme = AnsiTheme.current;
    final box = theme.box;
    final lines = <String>[];

    String label(String name, String path, {required bool blocked}) {
      final state = FS.isDirectory(path)
          ? ''
          : ' ${blocked ? '(blocked)' : '(missing)'}'.dim;

      return '${name.bold.foreground(theme.highlight)}$state';
    }

    void add(String parent, List<Folder> folders, String indent) {
      for (final (i, folder) in folders.indexed) {
        final isLast = i == folders.length - 1;
        final path = FS.join(parent, folder.name);
        final branch = '$indent${isLast ? box.bottomLeft : box.teeLeft}';
        final text = label(
          folder.name,
          path,
          blocked: _conflictAt(path) != null,
        );
        lines.add(
          '${'$branch${box.horizontal} '.foreground(theme.border)}$text',
        );
        add(path, folder.subFolders, '$indent${isLast ? ' ' : box.vertical}  ');
      }
    }

    final name = FS.basename(FS.absolute(_rootPath));
    lines.add(label(name, _rootPath, blocked: _rootProblem() != null));
    add(_rootPath, folders, '');

    return lines.join('\n');
  }

  /// Prints [tree], so you can see what is missing before you [create] it.
  ///
  /// ```text
  /// my_app
  /// ├─ assets
  /// │  ╰─ images (missing)
  /// ╰─ logs
  /// ```
  void showTree() => tree().split('\n').forEach(AnsiTheme.say);

  String get _rootPath => root.path.isEmpty ? '.' : root.path;

  /// What stops [root] from being a folder, looking at its parents too.
  FileError? _rootProblem() {
    var path = FS.absolute(_rootPath);
    while (!FS.exists(path) && !FS.isLink(path)) {
      final parent = FS.dirname(path);
      if (parent == path) return FileError('No such drive or folder', path);
      path = parent;
    }

    return FS.isDirectory(path)
        ? null
        : FileError('This is in the way of a folder', path);
  }

  /// What stops a folder from being at [path], or null if nothing does.
  static String? _conflictAt(String path) {
    if (FS.isDirectory(path)) return null;
    if (FS.exists(path)) return 'A file is in the way of a folder';

    return FS.isLink(path) ? 'A broken link is in the way of a folder' : null;
  }

  static Iterable<FileError> _problemsIn(
    String parent,
    List<Folder> folders,
  ) sync* {
    final seen = <String>{};
    for (final folder in folders) {
      final path = FS.join(parent, folder.name);
      final nameProblem = _nameProblem(folder.name);
      if (nameProblem != null) {
        // The path would be misleading here, as the name can change all of it.
        yield FileError('$nameProblem in $parent', '"${folder.name}"');
        continue;
      }
      if (!seen.add(_nameKey(folder.name))) {
        yield FileError('Name used twice in the same folder', path);
        continue;
      }

      final conflict = _conflictAt(path);
      if (conflict != null) yield FileError(conflict, path);
      yield* _problemsIn(path, folder.subFolders);
    }
  }

  /// The paths of all [folders] and their sub-folders, parents first.
  static Iterable<String> _walk(String parent, List<Folder> folders) sync* {
    for (final folder in folders) {
      final path = FS.join(parent, folder.name);
      yield path;
      yield* _walk(path, folder.subFolders);
    }
  }

  /// The folders directly in [parent], sorted. Empty if it can't be opened.
  static List<String> _foldersIn(String parent) {
    try {
      return [
        for (final entity in Directory(parent).listSync(followLinks: false))
          if (entity is Directory) entity.path,
      ]..sort();
    } on FileSystemException {
      return const [];
    }
  }

  static bool _isHidden(String path) => FS.basename(path).startsWith('.');

  /// [name] in a form that is the same for names that clash on this system.
  static String _nameKey(String name) =>
      Platform.isWindows || Platform.isMacOS ? name.toLowerCase() : name;

  static final RegExp _windowsBadCharacters = RegExp(r'[<>:"\\|?*\x00-\x1F]');

  /// Names Windows keeps for devices, with or without an extension.
  static final RegExp _windowsReserved = RegExp(
    r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\..*)?$',
    caseSensitive: false,
  );

  /// Why [name] can't be used for a folder here, or null if it can.
  static String? _nameProblem(String name) {
    if (name.trim().isEmpty) return 'Empty name';
    if (name == '.' || name == '..' || name.contains('/')) {
      return 'Not a single name';
    }
    if (name.contains('\x00'))
      return 'Name has a character that is not allowed';
    if (!Platform.isWindows) return null;

    if (name.contains(r'\')) return 'Not a single name';
    if (_windowsBadCharacters.hasMatch(name)) {
      return 'Name has a character that is not allowed';
    }
    if (name.endsWith('.') || name.endsWith(' ')) {
      return 'Name ends with a dot or space';
    }

    return _windowsReserved.hasMatch(name) ? 'Name kept by Windows' : null;
  }
}

/// A folder in a [FolderStructure], with any folders that go inside it.
///
/// ```dart
/// const Folder('assets', [Folder('images'), Folder('fonts')]);
/// ```
///
/// {@category core}
class Folder {
  /// The name of this folder, like `assets`.
  ///
  /// This must be a single name and not a path, so `assets/images` isn't
  /// allowed. [FolderStructure.check] finds names that can't be used.
  final String name;

  /// The folders directly inside this one.
  final List<Folder> subFolders;

  /// Describes a folder called [name] with [subFolders] inside it.
  const Folder(this.name, [this.subFolders = const []]);
}
