import 'dart:convert';

import 'package:cmdline/ansi_constants.dart';
import 'package:cmdline/cmdline.dart';

/// Debug helpers for [Ansi] that log to the console.
///
/// Kept apart from [Ansi] because logging needs `dart:io`, which isn't
/// available on the web.
extension AnsiDebug on Ansi {
  /// Shows the code names
  String get printCharcodes {
    final List<int> codeUnits = string.codeUnits.toList();
    for (final int byte in codeUnits) {
      debug(utf8.decode([byte], allowMalformed: true));
    }
    return string.replaceAll(ESC, '\\${ESC.codeUnits}');
  }
}
