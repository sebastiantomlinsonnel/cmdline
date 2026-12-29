import 'dart:io';

/// File system helpers for path strings.
///
/// Kept apart from `StringsExtension` because they need `dart:io`, which
/// isn't available on the web.
extension StringIoExtension on String {
  /// A [Directory] at this path.
  Directory get dir => Directory(this);

  /// A [File] at this path.
  File get file => File(this);
}
