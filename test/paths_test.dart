import 'package:cmdline/cmdline_web.dart';
import 'package:test/test.dart';

const _posix = Paths(PathStyle.posix, current: '/home/me');
const _windows = Paths(PathStyle.windows, current: r'C:\Users\me');
const _url = Paths(PathStyle.url, current: 'https://x.com/app');

void main() {
  test('join starts over at absolute parts and keeps the drive', () {
    expect(_posix.join('a', '', 'b/', 'c'), 'a/b/c');
    expect(_posix.join('a', '/b'), '/b');
    expect(_windows.join(r'C:\a', r'\b'), r'C:\b');
    expect(_windows.join(r'\\pc\share\a', r'\b'), r'\\pc\share\b');
    expect(_windows.join(r'C:\a', r'D:\b'), r'D:\b');
    expect(_url.join('https://x.com/a', '/b'), 'https://x.com/b');
    expect(_url.join('file:///C:/a', '/b'), 'file:///C:/b');
    expect(_url.join('file://', 'a'), 'file:///a');
    expect(
      _posix.joinAll([for (var i = 0; i < 20; i++) 'a']).split('/').length,
      20,
    );
  });

  test('normalize works out dots, separators and roots', () {
    expect(_posix.normalize(''), '.');
    expect(_posix.normalize('a/./b//../c/'), 'a/c');
    expect(_posix.normalize('../../a'), '../../a');
    expect(_posix.normalize('/../a'), '/a');
    expect(_windows.normalize('C:/a/../b'), r'C:\b');
    expect(_windows.normalize(r'C:..\a'), r'C:..\a');
    expect(_windows.normalize(r'\\pc\share\..\a'), r'\\pc\share\a');
    expect(_url.normalize('https://x.com/a/../b'), 'https://x.com/b');
  });

  test('split puts the root first', () {
    expect(_posix.split('/a//b/'), ['/', 'a', 'b']);
    expect(_windows.split(r'C:\a/b'), [r'C:\', 'a', 'b']);
    expect(_url.split('https://x.com/a'), ['https://x.com', 'a']);
    expect(_posix.split(''), isEmpty);
  });

  test('absolute, relative and root-relative', () {
    expect(_posix.isAbsolute('/a'), isTrue);
    expect(_windows.isAbsolute(r'\a'), isTrue);
    expect(_windows.isAbsolute('/a'), isTrue);
    expect(_url.isAbsolute('/a'), isTrue);
    expect(_windows.isRootRelative(r'\a'), isTrue);
    expect(_windows.isRelative('C:a'), isTrue);
    expect(_windows.absolute(r'\a'), r'C:\a');
    expect(_windows.absolute('c:a'), r'C:\Users\me\a');
    expect(_windows.absolute('D:a'), r'D:\a');
    expect(_url.absolute('/a'), 'https://x.com/a');
    expect(_posix.absolute('a', 'b', '../c'), '/home/me/a/c');
    expect(_windows.toUri(r'\a').toString(), 'file:///C:/a');
  });

  test('relative finds the way between folders', () {
    expect(_posix.relative('/home/me/a'), 'a');
    expect(_posix.relative('/home/you'), '../you');
    expect(_posix.relative('/a/b', from: '/a/b'), '.');
    expect(_posix.relative('a/b', from: 'a/c/d'), '../../b');
    expect(_windows.relative(r'c:\users\ME\a'), 'a');
    expect(_windows.relative(r'D:\a'), r'D:\a');
    expect(Paths.posix.relative('/a', from: 'b'), '/a');
    expect(() => Paths.posix.relative('a', from: '/b'), throwsArgumentError);
    expect(() => Paths.posix.relative('a', from: '../b'), throwsArgumentError);
  });

  test('isWithin, equals and hash compare places, not text', () {
    expect(_posix.isWithin('/a', '/a/b'), isTrue);
    expect(_posix.isWithin('/a', '/ab'), isFalse);
    expect(_posix.isWithin('/a', '/a'), isFalse);
    expect(_posix.isWithin('/a', '/a/../b'), isFalse);
    expect(_posix.isWithin('/', '/a'), isTrue);
    expect(Paths.posix.isWithin('..', '../..'), isFalse);
    expect(_windows.isWithin(r'C:\A', 'c:/a/b'), isTrue);
    expect(_posix.equals('a/../b', '/home/me/b'), isTrue);
    expect(_posix.equals('a', 'A'), isFalse);
    expect(_windows.equals(r'users\..\A', 'a/'), isTrue);
    expect(_windows.hash('A/b'), _windows.hash(r'a\.\B'));
  });

  test('names and endings', () {
    expect(_posix.basename('a/b.txt/'), 'b.txt');
    expect(_posix.dirname('/a'), '/');
    expect(_posix.basenameWithoutExtension('/'), '');
    expect(_posix.dirname('a'), '.');
    expect(_windows.dirname(r'C:\a'), r'C:\');
    expect(_posix.basenameWithoutExtension('a/..'), '..');
    expect(_posix.fileExtension('a.b/c'), '');
    expect(_posix.fileExtension('.bashrc'), '');
    expect(_posix.fileExtension('x.tar.gz', 2), '.tar.gz');
    expect(_posix.fileExtension('x.tar.gz', 9), '.tar.gz');
    expect(() => _posix.fileExtension('x', 0), throwsRangeError);
    expect(_url.fileExtension('https://x.com'), '');
    expect(_posix.withoutExtension('a.b/c.d'), 'a.b/c');
    expect(_posix.setExtension('a/b.dart', '.js'), 'a/b.js');
    expect(_posix.setExtension('a/b', '.js'), 'a/b.js');
  });

  test('converts to and from addresses', () {
    expect(_posix.toUri('/a b/c').toString(), 'file:///a%20b/c');
    expect(_posix.toUri('a/b').toString(), 'a/b');
    expect(_posix.toUri('//a//b//').toString(), 'file:///a/b/');
    expect(_url.toUri('//a').toString(), 'https://x.com/a');
    expect(_windows.toUri(r'C:\a b').toString(), 'file:///C:/a%20b');
    expect(_windows.toUri(r'\a').toString(), 'file:///C:/a');
    expect(_windows.toUri(r'\a\').toString(), 'file:///C:/a/');
    expect(_windows.fromUri('file:///C:/a%20b'), r'C:\a b');
    expect(_windows.fromUri('file://pc/share/a'), r'\\pc\share\a');
    expect(_posix.fromUri(Uri.parse('file:///a%20b')), '/a b');
    expect(() => _posix.fromUri('https://x.com'), throwsArgumentError);
    expect(_posix.prettyUri('file:///home/me/a'), 'a');
    expect(_posix.prettyUri('file:///b'), '/b');
    expect(_posix.prettyUri('https://x.com/a'), 'https://x.com/a');
    expect(_url.prettyUri('https://x.com/app/a'), 'a');
  });

  test('PathMap and PathSet treat equal paths as one', () {
    final map = PathMap.of({'a/b': 1, 'a/./b': 2}, paths: _posix);
    expect(map, {'a/b': 2});
    expect(map['/home/me/a/b'], 2);

    final set = PathSet.of(['a', './a', 'b'], paths: _posix);
    expect(set.toList(), ['a', 'b']);
    expect(set.contains('c/../b'), isTrue);
    expect(set.toSet().contains('./a'), isTrue);
    expect(set.remove('./a'), isTrue);
    expect(set, hasLength(1));
  });

  test('platform knows its current folder', () {
    expect(Paths.platform.isAbsolute(Paths.platform.current), isTrue);
    expect(Paths.platform.relative(Paths.platform.current), '.');
  });
}
