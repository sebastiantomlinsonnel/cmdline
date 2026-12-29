/// Describes a project's folders, then creates what is missing.
///
/// Works in a temporary folder, which is deleted at the end.
///
///   dart run example/file_structure.dart
library;

import 'dart:io';

import 'package:cmdline/cmdline.dart';

void main() {
  final temp = Directory.systemTemp.createTempSync('file_structure_');
  try {
    final structure = FolderStructure(
      Directory(FS.join(temp.path, 'my_app')),
      folders: const [
        Folder('assets', [Folder('images'), Folder('fonts')]),
        Folder('logs'),
      ],
    );

    AnsiTheme.say('Before:');
    structure.showTree();

    final created = structure.create();
    AnsiTheme.say('\nCreated ${created.length} folders:');
    structure.showTree();

    AnsiTheme.say('\nImages go in ${structure.path('assets/images')}');
  } finally {
    temp.deleteSync(recursive: true);
  }
}
