import 'dart:io';

import 'int.dart';

/// Helpers shared by files, folders and links.
///
/// ```dart
/// File('C:/projects/app/pubspec.yaml').name; // 'pubspec.yaml'
/// Directory('lib/src/').name;               // 'src'
/// ```
extension FileSystemEntityExtensions on FileSystemEntity {
  /// The last part of the path, like `notes.txt` or `src`.
  ///
  /// Trailing slashes are ignored. On Windows both `/` and `\` count as
  /// separators.
  String get name {
    final List<String> parts = path
        .split(Platform.isWindows ? RegExp(r'[\\/]') : RegExp('/'))
        .where((part) => part.isNotEmpty)
        .toList();

    return parts.isEmpty ? path : parts.last;
  }
}

/// Helpers for reading, writing and describing a [File].
///
/// ```dart
/// final log = File('logs/today.log').ensureExists();
/// log.appendLine('Started');
/// log.extension;     // '.log'
/// log.readableSize;  // '7 B'
/// ```
extension FileExtensions on File {
  /// The file's extension including the dot, like `.txt`.
  ///
  /// Gives an empty string if there isn't one. A name that starts with a
  /// dot, like `.gitignore`, has no extension.
  String get extension {
    final String fileName = name;
    final int dot = fileName.lastIndexOf('.');

    return dot <= 0 ? '' : fileName.substring(dot);
  }

  /// The file's name without its extension, like `notes`.
  String get nameWithoutExtension {
    final String fileName = name;

    return fileName.substring(0, fileName.length - extension.length);
  }

  /// The file's size as readable text, like `1.5 KB`.
  ///
  /// Throws if the file doesn't exist.
  String get readableSize => lengthSync().toFileSize();

  /// Whether the file has nothing in it.
  ///
  /// Throws if the file doesn't exist.
  bool get isEmpty => lengthSync() == 0;

  /// Creates the file, and any missing folders, if it doesn't exist yet.
  ///
  /// Gives back this file so you can keep going.
  File ensureExists() {
    if (!existsSync()) createSync(recursive: true);

    return this;
  }

  /// Adds [text] to the end of the file.
  ///
  /// Creates the file if it doesn't exist.
  void appendText(String text) =>
      writeAsStringSync(text, mode: FileMode.append);

  /// Adds [line] and a line break to the end of the file.
  ///
  /// Uses this system's line ending. Creates the file if it doesn't exist.
  void appendLine(String line) => appendText('$line${Platform.lineTerminator}');
}
