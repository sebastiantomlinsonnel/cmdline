import 'dart:io';

/// Extensions for [Directory]
///
/// ```dart
/// final out = Directory('build/out').ensureExists();
/// out.childFile('report.txt').writeAsStringSync('done');
/// out.files(recursive: true); // every file inside
/// out.sizeInBytes();          // total size of everything inside
/// ```
extension DirectoryExtension on Directory {
  /// Gets a list of all the file names
  List<String> filenames({bool recursive = false}) {
    final List<FileSystemEntity> entities = this.listSync(recursive: recursive);
    final List<String> _temp = [];
    for (final element in entities) {
      _temp.add(element.path);
    }
    return _temp;
  }

  /// Every file in this folder.
  ///
  /// Pass [recursive] to include files in sub-folders too.
  List<File> files({bool recursive = false}) =>
      listSync(recursive: recursive).whereType<File>().toList();

  /// Every sub-folder in this folder.
  ///
  /// Pass [recursive] to include sub-folders of sub-folders too.
  List<Directory> directories({bool recursive = false}) =>
      listSync(recursive: recursive).whereType<Directory>().toList();

  /// Whether this folder has nothing in it.
  ///
  /// Throws if the folder doesn't exist.
  bool get isEmpty => listSync().isEmpty;

  /// The path of [name] inside this folder.
  String _join(String name) {
    final String separator = Platform.pathSeparator;

    return path.endsWith(separator) || path.endsWith('/')
        ? '$path$name'
        : '$path$separator$name';
  }

  /// The file called [name] inside this folder.
  ///
  /// The file doesn't have to exist yet.
  File childFile(String name) => File(_join(name));

  /// The folder called [name] inside this folder.
  ///
  /// The folder doesn't have to exist yet.
  Directory childDirectory(String name) => Directory(_join(name));

  /// Creates this folder, and any missing parent folders, if needed.
  ///
  /// Gives back this folder so you can keep going.
  Directory ensureExists() {
    if (!existsSync()) createSync(recursive: true);

    return this;
  }

  /// The total size of every file inside, in bytes.
  ///
  /// Includes files in sub-folders.
  int sizeInBytes() {
    var total = 0;
    for (final File file in files(recursive: true)) {
      total += file.lengthSync();
    }

    return total;
  }

  /// Deletes everything inside this folder but keeps the folder itself.
  ///
  /// This can't be undone.
  void deleteContents() {
    for (final FileSystemEntity entity in listSync()) {
      entity.deleteSync(recursive: true);
    }
  }
}
