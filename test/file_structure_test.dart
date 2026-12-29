import 'dart:io';

import 'package:cmdline/cmdline.dart';
import 'package:test/test.dart';

void main() {
  late Directory temp;
  late Directory root;
  String at(String a, [String? b, String? c]) => FS.join(root.path, a, b, c);
  FolderStructure of(List<Folder> folders) =>
      FolderStructure(root, folders: folders);

  setUp(() {
    AnsiTheme.useColour = false;
    temp = Directory.systemTemp.createTempSync('cmdline_structure_');
    root = Directory(FS.join(temp.path, 'root'));
  });
  tearDown(() => temp.deleteSync(recursive: true));

  final throwsFileError = throwsA(isA<FileError>());
  const sample = [
    Folder('a', [Folder('b')]),
    Folder('c'),
  ];

  test('creates what is missing and says what it made', () {
    final structure = of(sample);
    final all = [root.path, at('a'), at('a', 'b'), at('c')];
    expect(structure.missing(), all);
    expect(structure.isComplete, isFalse);
    expect(root.existsSync(), isFalse, reason: 'missing() changes nothing');

    expect(structure.create(), all);
    expect(structure.isComplete, isTrue);
    expect(structure.create(), isEmpty);

    Directory(at('a', 'b')).deleteSync();
    expect(structure.create(), [at('a', 'b')]);
  });

  test('creates the root and its parents without any folders', () {
    final deep = Directory(FS.join(temp.path, 'x', 'y'));
    expect(FolderStructure(deep).create(), [deep.path]);
    expect(deep.existsSync(), isTrue);
  });

  test('leaves what is in the folders alone', () {
    of(sample).create();
    final file = File(at('a', 'mine.txt'))..writeAsStringSync('mine');
    Directory(at('a', 'b')).deleteSync();
    of(sample).create();
    expect(file.readAsStringSync(), 'mine');
  });

  test('refuses names that are not a single name', () {
    for (final name in ['', ' ', '.', '..', '../out', 'a/b', temp.path]) {
      final structure = of([const Folder('first'), Folder(name)]);
      expect(structure.check(), hasLength(1), reason: '"$name"');
      expect(structure.create, throwsFileError, reason: '"$name"');
    }
    expect(root.existsSync(), isFalse, reason: 'nothing is half created');
    expect(FS.exists(FS.join(temp.path, 'out')), isFalse);
  });

  test('refuses names Windows can not use', () {
    for (final name in [
      'a?b',
      'dot.',
      'space ',
      r'a\b',
      'C:x',
      'NUL',
      'aux.c',
    ]) {
      final structure = of([Folder(name)]);
      expect(structure.check(), hasLength(1), reason: '"$name"');
      expect(structure.missing, returnsNormally, reason: '"$name"');
    }
    expect(of(const [Folder('console'), Folder('com10')]).check(), isEmpty);
  }, testOn: 'windows');

  test('refuses a name used twice in one folder', () {
    expect(of(const [Folder('a'), Folder('a')]).create, throwsFileError);
    expect(
      of(const [Folder('a'), Folder('A')]).check(),
      hasLength(Platform.isWindows || Platform.isMacOS ? 1 : 0),
    );
    expect(
      of(const [
        Folder('a', [Folder('a')]),
      ]).check(),
      isEmpty,
    );
  });

  test('creates nothing when something is in the way', () {
    root.createSync();
    File(at('file')).writeAsStringSync('x');
    final structure = of(const [
      Folder('before'),
      Folder('file', [Folder('inside')]),
    ]);
    expect(structure.check().map((e) => e.path), [at('file')]);
    expect(structure.create, throwsFileError);
    expect(FS.exists(at('before')), isFalse);
    expect(File(at('file')).readAsStringSync(), 'x');
  });

  test('finds a file in the way of the root or its parents', () {
    final file = File(FS.join(temp.path, 'file'))..writeAsStringSync('x');
    for (final path in [file.path, FS.join(file.path, 'deep', 'er')]) {
      final structure = FolderStructure(Directory(path));
      expect(structure.check().single.path, file.path);
      expect(structure.create, throwsFileError);
    }
  });

  test('path finds folders and catches typing mistakes', () {
    final structure = of(sample);
    expect(structure.path('c'), at('c'));
    expect(structure.path('./a/../a/b/'), at('a', 'b'));
    expect(structure.path('.'), root.path);
    for (final wrong in ['x', 'a/x', 'c/a', '..', temp.path]) {
      expect(() => structure.path(wrong), throwsFileError, reason: wrong);
    }
  });

  test('extras lists folders that are not described', () {
    final structure = of(sample);
    expect(structure.extras(), isEmpty, reason: 'no root yet');
    structure.create();
    Directory(at('new', 'deep')).createSync(recursive: true);
    Directory(at('a', 'x')).createSync();
    File(at('a', 'file.txt')).createSync();
    Directory(at('.hidden')).createSync();
    expect(structure.extras(), [at('a', 'x'), at('new')]);
    expect(structure.extras(includeHidden: true), [
      at('.hidden'),
      at('a', 'x'),
      at('new'),
    ]);
  });

  test('fromDirectory describes what is there', () {
    expect(() => FolderStructure.fromDirectory(root), throwsFileError);
    of(sample).create();
    Directory(at('.git')).createSync();
    File(at('file.txt')).createSync();

    final found = FolderStructure.fromDirectory(root);
    expect(found.folders.map((f) => f.name), ['a', 'c']);
    final copy = Directory(FS.join(temp.path, 'copy'));
    expect(
      FolderStructure(copy, folders: found.folders).create(),
      hasLength(4),
    );
    expect(FS.isDirectory(FS.join(copy.path, 'a', 'b')), isTrue);

    final all = FolderStructure.fromDirectory(root, includeHidden: true);
    expect(all.folders.map((f) => f.name), ['.git', 'a', 'c']);
    expect(all.isComplete, isTrue);
    expect(all.extras(includeHidden: true), isEmpty);
  });

  test('tree marks what is missing or blocked', () {
    root.createSync();
    Directory(at('a')).createSync();
    File(at('c')).createSync();
    final lines = of(sample).tree().plain.split('\n');
    expect(lines.map((l) => l.replaceAll(RegExp('^[^a-z]+'), '')), [
      'root',
      'a',
      'b (missing)',
      'c (blocked)',
    ]);
  });
}
