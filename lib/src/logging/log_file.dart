import 'dart:io';

import 'package:cmdline/cmdline.dart';

/// Saves every log line to a file on disk.
///
/// Needs a real file system, so it isn't available on the web.
///
/// ```dart
/// final LogFile file = LogFile('logs/run.log');
/// log('hello'); // goes to the console AND the file
/// file.close();
/// log('bye'); // console only
/// ```
///
/// To start saving later, pass `openNow: false` and call [open] when ready.
///
/// {@category logging}
class LogFile {
  /// Where the file lives on disk.
  final String path;

  /// The open file the lines are written into.
  late RandomAccessFile _file;

  /// Whether the file was opened before, so opening again must not empty it.
  bool _wasOpened = false;

  /// Whether lines are still being saved. False after [close].
  bool isOpen = false;

  /// Whether ansi characters are written
  bool includeAnsi;

  /// Whether to append to the file if it exists
  bool append;

  /// The file
  File get file => File(this.path);

  /// Opens [path] and starts saving every log line to it.
  ///
  /// Missing folders are created. With [append] off, the file is emptied
  /// first. With [openNow] off, nothing is saved until you call [open].
  LogFile(
    this.path, {
    this.append = true,
    this.includeAnsi = false,
    bool openNow = true,
  }) {
    if (openNow) open();
  }

  /// Writes one line to the file.
  void _write(String line) {
    includeAnsi
        ? _file.writeStringSync('$line\n')
        : _file.writeStringSync('${line.plain}\n');
  }

  /// Opens the file and starts saving logs.
  ///
  /// Does nothing if it is already open. After [close], it carries on at the
  /// end of the file, even with [append] off.
  void open() {
    if (isOpen) return;

    file.parent.createSync(recursive: true);
    _file = file.openSync(
      mode: append || _wasOpened
          ? FileMode.writeOnlyAppend
          : FileMode.writeOnly,
    );
    _wasOpened = true;
    isOpen = true;
    Logger.instance.listeners.add(_write);
  }

  /// Stops saving logs and closes the file.
  ///
  /// Safe to call more than once. `remove(_write)` finds the right function
  /// because Dart treats two tear-offs of the same method on the same object
  /// as equal.
  void close() {
    if (!isOpen) return;
    isOpen = false;
    Logger.instance.listeners.remove(_write);
    _file.closeSync();
  }
}
