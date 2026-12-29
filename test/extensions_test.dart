import 'dart:io';

import 'package:cmdline/core.dart';
import 'package:test/test.dart';

enum _Theme { darkMode, light_contrast }

void main() {
  group('bool', () {
    test('null-safe helpers', () {
      const bool? missing = null;
      expect(missing.validate(), isFalse);
      expect(missing.isTrue, isFalse);
      expect(missing.isFalse, isFalse);
      expect(missing.toggled, isTrue);
      expect(true.toInt(), 1);
      expect(true.toYesNo(), 'Yes');
      expect(false.toOnOff(), 'Off');
      expect(false.pick('a', 'b'), 'b');
    });
  });

  group('DateTime', () {
    final date = DateTime(2024, 1, 31, 13, 45, 7);

    test('start and end of periods', () {
      expect(date.startOfDay, DateTime(2024, 1, 31));
      expect(date.endOfDay, DateTime(2024, 1, 31, 23, 59, 59, 999, 999));
      expect(date.startOfMonth, DateTime(2024));
      expect(date.endOfYear.month, 12);
      expect(DateTime(2024, 2).daysInMonth, 29);
      expect(DateTime(2023, 2).daysInMonth, 28);
    });

    test('calendar arithmetic', () {
      expect(date.addMonths(1), DateTime(2024, 2, 29, 13, 45, 7));
      expect(date.addMonths(-2), DateTime(2023, 11, 30, 13, 45, 7));
      expect(DateTime(2024, 2, 29).addYears(1), DateTime(2025, 2, 28));
      expect(date.addDays(1), DateTime(2024, 2, 1, 13, 45, 7));
    });

    test('checks', () {
      expect(date.isLeapYear, isTrue);
      expect(DateTime(1900).isLeapYear, isFalse);
      expect(DateTime(2026, 11, 7).isWeekend, isTrue);
      expect(DateTime.now().isToday, isTrue);
      expect(DateTime.now().addDays(-1).isYesterday, isTrue);
      expect(DateTime.now().addDays(1).isTomorrow, isTrue);
      expect(date.isSameDay(DateTime(2024, 1, 31)), isTrue);
    });

    test('text', () {
      expect(date.toDateString(), '2024-01-31');
      expect(date.toTimeString(), '13:45:07');
      expect(date.monthName(), 'January');
      expect(date.weekdayName(short: true), 'Wed');
      final from = DateTime(2024, 2, 1);
      expect(
        from.subtract(const Duration(hours: 3)).timeAgo(from: from),
        '3 hours ago',
      );
      expect(
        from.add(const Duration(days: 2)).timeAgo(from: from),
        'in 2 days',
      );
      expect(from.timeAgo(from: from), 'just now');
      expect(DateTime(2000, 6, 15).yearsSince(on: DateTime(2026, 6, 14)), 25);
      expect(DateTime(2000, 6, 15).yearsSince(on: DateTime(2026, 6, 15)), 26);
    });
  });

  group('Duration', () {
    test('formatting', () {
      expect(const Duration(minutes: 90).toPretty(), '1h 30m');
      expect(const Duration(milliseconds: 1250).toPretty(), '1s 250ms');
      expect(const Duration(microseconds: 5).toPretty(), '5µs');
      expect(Duration.zero.toPretty(), '0s');
      expect(const Duration(seconds: -90).toPretty(), '-1m 30s');
      expect(const Duration(seconds: 3725).toClock(), '01:02:05');
      expect(const Duration(milliseconds: 1500).inSecondsDecimal, 1.5);
      expect(const Duration(days: 15).inWeeks, 2);
    });
  });

  group('Iterable', () {
    final words = ['apple', 'avocado', 'banana', 'cherry'];

    test('searching and counting', () {
      expect(words.find((w) => w.startsWith('b')), 'banana');
      expect(words.find((w) => w.startsWith('z')), isNull);
      expect(words.findLast((w) => w.startsWith('a')), 'avocado');
      expect(words.countWhere((w) => w.contains('a')), 3);
      expect(words.noneMatch((w) => w.isEmpty), isTrue);
      expect([1, 2, 1].hasDuplicates, isTrue);
      expect(['a', 'b', 'a'].frequencies, {'a': 2, 'b': 1});
    });

    test('grouping and slicing', () {
      expect(words.groupBy((w) => w[0]), {
        'a': ['apple', 'avocado'],
        'b': ['banana'],
        'c': ['cherry'],
      });
      expect(words.distinctBy((w) => w.length), ['apple', 'avocado', 'banana']);
      expect(words.associateBy((w) => w[0])['a'], 'avocado');
      expect([1, 2, 3, 4, 5].chunked(2), [
        [1, 2],
        [3, 4],
        [5],
      ]);
      final (evens, odds) = [1, 2, 3, 4].partition((n) => n.isEven);
      expect(evens, [2, 4]);
      expect(odds, [1, 3]);
      expect([1, 2, 3].takeLast(2), [2, 3]);
      expect([1, 2, 3].skipLast(2), [1]);
      expect([1, 2, 3].intersperse(0), [1, 0, 2, 0, 3]);
      expect(['a', 'b', 'c'].toSentence(), 'a, b and c');
    });

    test('ordering', () {
      expect(words.orderBy((w) => w.length).first, 'apple');
      expect(words.orderByDescending((w) => w.length).first, 'avocado');
      expect(words.largestBy((w) => w.length), 'avocado');
      expect(words.smallestBy((w) => w.length), 'apple');
      expect(<String>[].largestBy((w) => w.length), isNull);
    });

    test('numbers', () {
      final int total = [3, 1, 2].total;
      expect(total, 6);
      expect([1.5, 2.5].total, 4.0);
      expect([3, 1, 2].mean, 2.0);
      expect([3, 1, 2].highest, 3);
      expect([3, 1, 2].lowest, 1);
      expect([3, 1, 4].median, 3.0);
      expect([4, 1, 3, 2].median, 2.5);
      expect(<int>[].mean, isNull);
    });
  });

  group('List', () {
    test('editing', () {
      final items = ['a', 'b', 'c'];
      items.swap(0, 2);
      expect(items, ['c', 'b', 'a']);
      items.move(0, 2);
      expect(items, ['b', 'a', 'c']);
      expect(items.addIfAbsent('a'), isFalse);
      expect(items.removeFirstWhere((s) => s == 'a'), isTrue);
      expect([1, 2, 3, 4].rotated(1), [2, 3, 4, 1]);
      expect([1, 2, 3, 4].rotated(-1), [4, 1, 2, 3]);
    });
  });

  group('Map', () {
    final ages = {'Ann': 31, 'Bob': 17, 'Cat': 45};

    test('reshaping', () {
      expect(ages.where((_, age) => age >= 18), {'Ann': 31, 'Cat': 45});
      expect(ages.whereKey((k) => k == 'Bob'), {'Bob': 17});
      expect(ages.mapValues((a) => a + 1)['Bob'], 18);
      expect(ages.mapKeys((k) => k.toLowerCase()).keys, ['ann', 'bob', 'cat']);
      expect(ages.inverted[17], 'Bob');
      expect(ages.keyOf(45), 'Cat');
      expect(ages.getOr('Dan', 0), 0);
      expect(ages.mergedWith({'Bob': 18})['Bob'], 18);
      expect({'b': 1, 'a': 2}.sortedByKey().first.key, 'a');
      expect({'a': 1, 'b': null}.withoutNulls, {'a': 1});
      const Map<String, int>? missing = null;
      expect(missing.validate(), isEmpty);
      expect(missing.isNullOrEmpty, isTrue);
    });
  });

  group('Set', () {
    test('toggle and compare', () {
      final selected = {'a', 'b'};
      expect(selected.toggle('b'), isFalse);
      expect(selected.toggle('c'), isTrue);
      expect(selected, {'a', 'c'});
      expect({'a'}.isSubsetOf({'a', 'b'}), isTrue);
      expect({'a', 'b'}.isSupersetOf({'a'}), isTrue);
      expect({'a'}.isDisjointFrom({'b'}), isTrue);
    });
  });

  group('String', () {
    test('case conversion', () {
      expect('hello world'.capitalised, 'Hello world');
      expect('hELLO wORLD'.titleCase, 'Hello World');
      expect('dart_vm'.camelCase, 'dartVm');
      expect('dart-vm'.pascalCase, 'DartVm');
      expect('dartVm'.snakeCase, 'dart_vm');
      expect('dartVm'.kebabCase, 'dart-vm');
      expect('abc'.reversed, 'cba');
      expect('ABC'.isUpperCase(), isTrue);
    });

    test('editing and parsing', () {
      expect('banana'.countOf('an'), 2);
      expect('v1.2'.removePrefix('v'), '1.2');
      expect('file.txt'.removeSuffix('.txt'), 'file');
      expect('path'.ensureSuffix('/'), 'path/');
      expect('/path'.ensurePrefix('/'), '/path');
      expect(' 42 '.toIntOrNull(), 42);
      expect('4.5'.toDoubleOrNull(), 4.5);
      expect('x'.toIntOrNull(), isNull);
      expect('YES'.toBoolOrNull(), isTrue);
      expect('off'.toBoolOrNull(), isFalse);
      expect('maybe'.toBoolOrNull(), isNull);
      expect('hi'.quoted, '"hi"');
      expect('Hello World'.abbreviate(6), 'Hel...');
    });

    test('checks and encoding', () {
      expect('   '.isBlank, isTrue);
      expect('a@b.co'.isEmail, isTrue);
      expect('not an email'.isEmail, isFalse);
      expect('https://dart.dev'.isUrl, isTrue);
      expect('dart.dev'.isUrl, isFalse);
      expect('Hi'.base64Encoded, 'SGk=');
      expect('SGk='.base64Decoded, 'Hi');
      const String? missing = null;
      expect(missing.validate(), '');
      expect(missing.isNullOrBlank, isTrue);
      expect(' '.isNullOrBlank, isTrue);
      expect(missing.orIfBlank('x'), 'x');
    });
  });

  group('int', () {
    test('ranges and loops', () {
      expect(1.to(5).toList(), [1, 2, 3, 4, 5]);
      expect(5.to(1).toList(), [5, 4, 3, 2, 1]);
      expect(0.to(10, step: 5).toList(), [0, 5, 10]);
      expect(0.until(3).toList(), [0, 1, 2]);
      final seen = <int>[];
      3.times(seen.add);
      expect(seen, [0, 1, 2]);
    });

    test('formatting and maths', () {
      expect([1, 2, 3, 4, 11, 12, 13, 21, 22, 101, 111].map((n) => n.ordinal), [
        '1st', '2nd', '3rd', '4th', '11th', '12th', '13th', '21st', '22nd',
        '101st', '111th', //
      ]);
      expect(512.toFileSize(), '512 B');
      expect(1536.toFileSize(), '1.5 KB');
      expect((3 * 1024 * 1024 * 1024).toFileSize(), '3.0 GB');
      expect(7.zeroPad(3), '007');
      expect((-7).zeroPad(3), '-007');
      expect((-123).digits, [1, 2, 3]);
      expect([1, 2, 3, 4, 5, 25, 29, 97].where((n) => n.isPrime), [
        2,
        3,
        5,
        29,
        97,
      ]);
    });
  });

  group('Uri', () {
    final api = Uri.parse('https://example.com/v1/');

    test('building', () {
      expect(
        api.appendPath(['users', '42']).toString(),
        'https://example.com/v1/users/42',
      );
      final paged = api.withQueryParameter('page', '2');
      expect(paged.queryParameters, {'page': '2'});
      expect(
        paged.withoutQueryParameter('page').toString(),
        'https://example.com/v1/',
      );
      expect(api.lastSegment, 'v1');
      expect(api.isHttp, isTrue);
      expect(api.isSecure, isTrue);
    });
  });

  group('Future', () {
    test('failure and timing helpers', () async {
      expect(await Future<int>.error('boom').orNull(), isNull);
      expect(await Future<int>.error('boom').orElse(3), 3);
      final slow = Future<int>.delayed(const Duration(seconds: 1), () => 1);
      expect(
        await slow.timeoutOrNull(const Duration(milliseconds: 10)),
        isNull,
      );
      final (value, took) = await Future.value(5).timed();
      expect(value, 5);
      expect(took, lessThan(const Duration(seconds: 1)));
    });
  });

  group('Enum', () {
    test('labels and lookups', () {
      expect(_Theme.darkMode.label, 'Dark mode');
      expect(_Theme.light_contrast.label, 'Light contrast');
      expect(_Theme.values.byNameOrNull('nope'), isNull);
      expect(_Theme.values.byNameIgnoreCase('DARKMODE'), _Theme.darkMode);
    });
  });

  group('RegExp', () {
    test('find helpers', () {
      final number = RegExp(r'\d+');
      expect(number.find('order 66 of 99'), '66');
      expect(number.findAll('order 66 of 99'), ['66', '99']);
      expect(number.countIn('order 66 of 99'), 2);
      expect(number.matchesWhole('123'), isTrue);
      expect(number.matchesWhole('123abc'), isFalse);
      expect(RegExp('a|ab').matchesWhole('ab'), isTrue);
    });
  });

  group('bytes, Stopwatch, Object and Comparable', () {
    test('bytes', () {
      expect([72, 105].utf8Decode, 'Hi');
      expect([255, 0, 16].toHex(), 'ff0010');
      expect([255, 0].toHex(separator: ' ', upperCase: true), 'FF 00');
      expect([72, 105].toBase64(), 'SGk=');
    });

    test('Stopwatch lap resets', () {
      final watch = Stopwatch()..start();
      watch.lap();
      expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
      expect(watch.isRunning, isTrue);
    });

    test('Object chaining', () {
      expect('42'.let(int.parse), 42);
      expect(<int>[].also((it) => it.add(1)), [1]);
      expect(''.takeIf((s) => s.isNotEmpty), isNull);
      expect('x'.takeUnless((s) => s.isEmpty), 'x');
    });

    test('Comparable', () {
      expect('b'.isLessThan('c'), isTrue);
      const minute = Duration(minutes: 1);
      expect(const Duration(hours: 1).coerceIn(Duration.zero, minute), minute);
      expect(DateTime(2020).coerceAtLeast(DateTime(2021)), DateTime(2021));
    });
  });

  group('File and Directory', () {
    late Directory temp;

    setUp(() => temp = Directory.systemTemp.createTempSync('cmdline_ext_'));
    tearDown(() => temp.deleteSync(recursive: true));

    test('file helpers', () {
      final file = temp
          .childDirectory('logs')
          .childFile('today.log')
          .ensureExists();
      expect(file.name, 'today.log');
      expect(file.extension, '.log');
      expect(file.nameWithoutExtension, 'today');
      expect(file.isEmpty, isTrue);
      file.appendLine('Started');
      expect(file.readAsLinesSync(), ['Started']);
      expect(File('.gitignore').extension, '');
      expect(Directory('lib/src/').name, 'src');
    });

    test('directory helpers', () {
      expect(temp.isEmpty, isTrue);
      temp.childFile('a.txt').writeAsStringSync('12345');
      temp
          .childDirectory('sub')
          .ensureExists()
          .childFile('b.txt')
          .writeAsStringSync('678');
      expect(temp.files().map((f) => f.name), ['a.txt']);
      expect(temp.files(recursive: true), hasLength(2));
      expect(temp.directories().single.name, 'sub');
      expect(temp.sizeInBytes(), 8);
      temp.deleteContents();
      expect(temp.isEmpty, isTrue);
      expect(temp.existsSync(), isTrue);
    });
  });
}
