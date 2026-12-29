import 'dart:io';

import 'package:cmdline/cmdline.dart';
import 'package:test/test.dart';

void main() {
  late Directory temp;
  String at(String a, [String? b, String? c]) => FS.join(temp.path, a, b, c);
  String write(String path, String text) {
    FS.createDir(FS.dirname(path));
    File(path).writeAsStringSync(text);

    return path;
  }

  setUp(() => temp = Directory.systemTemp.createTempSync('cmdline_fs_'));
  tearDown(() => temp.deleteSync(recursive: true));

  final throwsFileError = throwsA(isA<FileError>());

  test('paths use this system and its current folder', () {
    expect(FS.separator, Platform.pathSeparator);
    expect(Paths.platform.current, FS.pwd);
    expect(FS.absolute('a'), FS.join(FS.pwd, 'a'));
    expect(FS.relative(FS.absolute('a')), 'a');
    expect(FS.fromUri(FS.toUri(temp.path)), temp.path);
  });

  test('has the names the path package uses', () {
    expect(FS.posix.join('a', 'b'), 'a/b');
    expect(FS.windows.join('a', 'b'), r'a\b');
    expect(FS.url.join('https://x.com', 'a'), 'https://x.com/a');
    expect(FS.context.join('a', 'b'), FS.join('a', 'b'));
    expect(FS.style, Platform.isWindows ? PathStyle.windows : PathStyle.posix);
    expect(FS.current, FS.pwd);
    expect(FS.extension('a.tar.gz', 2), '.tar.gz');
    expect(FS.posix.extension('a.dart'), '.dart');
    expect(FS.absolute('a', 'b', 'c'), FS.join(FS.pwd, 'a', 'b', 'c'));
    expect(FS.isAbsolute('/a'), isTrue);
  });

  test('moving or copying a file onto itself keeps it', () {
    final file = write(at('a.txt'), 'hi');
    FS.move(file, file, overwrite: true);
    FS.copy(file, file, overwrite: true);
    expect(File(file).readAsStringSync(), 'hi');
    expect(() => FS.move(file, file), throwsFileError);
  });

  test('move can change just the case of a name', () {
    FS.move(write(at('a.txt'), 'hi'), at('A.txt'));
    expect(temp.listSync().map((e) => FS.basename(e.path)), ['A.txt']);
  });

  test('move replaces a file when asked', () {
    final from = write(at('a'), 'new');
    final to = write(at('b'), 'old');
    expect(() => FS.move(from, to), throwsFileError);
    FS.move(from, to, overwrite: true);
    expect(File(to).readAsStringSync(), 'new');
    expect(FS.exists(from), isFalse);
  });

  test('moveTree refuses to move a folder into itself', () {
    final file = write(at('a', 'x.txt'), 'hi');
    for (final to in [at('a'), at('a', 'b', 'c')]) {
      expect(() => FS.moveTree(at('a'), to, overwrite: true), throwsFileError);
    }
    expect(File(file).readAsStringSync(), 'hi');
  });

  test('moveTree moves into new and existing folders', () {
    write(at('a', 'sub', 'x.txt'), 'x');
    FS.moveTree(at('a'), at('new', 'b'));
    expect(FS.exists(at('a')), isFalse);

    write(at('c', 'y.txt'), 'y');
    FS.moveTree(at('new', 'b'), at('c'));
    expect(FS.isFile(at('c', 'sub', 'x.txt')), isTrue);
    expect(FS.isFile(at('c', 'y.txt')), isTrue);
    expect(FS.exists(at('new', 'b')), isFalse);
  });

  test('copyTree can copy into its own sub-folder', () {
    write(at('a', 'x.txt'), 'x');
    write(at('a', 'copy', 'old.txt'), 'old');
    FS.copyTree(at('a'), at('a', 'copy'));
    expect(FS.isFile(at('a', 'copy', 'x.txt')), isTrue);
    expect(FS.exists(at('a', 'copy', 'copy')), isFalse);
    expect(
      () => FS.copyTree(at('a'), at('a'), overwrite: true),
      throwsFileError,
    );
  });

  test('find matches paths below the folder', () async {
    write(at('src', 'a.dart'), '');
    final found = await FS
        .find('src/*.dart', workingDirectory: temp.path)
        .toList();
    expect(found.map(FS.basename), ['a.dart']);
  });
}
