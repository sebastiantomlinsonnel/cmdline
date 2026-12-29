import 'dart:async';
import 'dart:io';

import 'package:cmdline/cmdline.dart';
import 'package:cmdline/testing.dart';
// package:test has its own `fail`; we want cmdline's log level one.
import 'package:test/test.dart' hide fail;

/// Runs [body] and gives back every line it sent to the console.
///
/// [Logger] prints with Dart's own `print`, which a zone can catch.
List<String> captured(void Function() body) {
  final List<String> lines = [];
  runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => lines.add(line),
    ),
  );
  return lines;
}

/// Puts the logger back to how it starts, so tests don't affect each other.
void resetLogger() {
  Logger.start();
  Logger.instance.listeners.clear();
}

void main() {
  setUp(resetLogger);
  tearDown(resetLogger);

  group('Logger.print', () {
    test('prints to the console', () {
      final lines = captured(() => Logger.print('hello'));
      expect(lines, ['hello']);
    });

    test('sends the line to every listener, then onLog', () {
      final List<String> order = [];
      Logger.instance.listeners
        ..add((line) => order.add('first $line'))
        ..add((line) => order.add('second $line'));
      Logger.instance.onLog = (line) => order.add('onLog $line');

      captured(() => Logger.print('x'));
      expect(order, ['first x', 'second x', 'onLog x']);
    });

    test('a listener removed from the list stops getting lines', () {
      final List<String> got = [];
      void listener(String line) => got.add(line);
      Logger.instance.listeners.add(listener);
      captured(() => Logger.print('one'));
      Logger.instance.listeners.remove(listener);
      captured(() => Logger.print('two'));
      expect(got, ['one']);
    });

    test('an error in onLog reaches the caller instead of looping', () {
      Logger.instance.onLog = (_) => throw StateError('boom');
      expect(
        () => captured(() => Logger.print('x')),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('Logger.getString', () {
    test('lines up the level name and the message', () {
      final line = Logger.getString('hi', Level.warn, showTimestamp: false);
      expect(line.plain, 'WARN      | hi');
    });

    test('uses the tag instead of the level name, upper cased', () {
      final line = Logger.getString(
        'hi',
        Level.log,
        showTimestamp: false,
        tag: 'net',
      );
      expect(line.plain, 'NET       | hi');
    });

    test('cuts long tags to 10 characters', () {
      final line = Logger.getString(
        'hi',
        Level.log,
        showTimestamp: false,
        tag: 'averyverylongtag',
      );
      expect(line.plain, 'AVERYVERYL| hi');
    });

    test('adds a timestamp when asked', () {
      final line = Logger.getString('hi', Level.log, showTimestamp: true);
      expect(
        line.plain,
        matches(RegExp(r'^\[\d\d:\d\d\+[ \d.]{3,4}(μs|ms|s)\] LOG       \| hi$')),
      );
    });

    test('falls back to showTimestampInOutput', () {
      Logger.instance.showTimestampInOutput = false;
      expect(Logger.getString('hi', Level.log).plain, 'LOG       | hi');
      Logger.instance.showTimestampInOutput = true;
      expect(Logger.getString('hi', Level.log).plain, startsWith('['));
    });

    test('turns any object into text', () {
      final line = Logger.getString(42, Level.log, showTimestamp: false);
      expect(line.plain, 'LOG       | 42');
      final nothing = Logger.getString(null, Level.log, showTimestamp: false);
      expect(nothing.plain, 'LOG       | null');
    });

    test('every level has its own colour', () {
      final colours = {
        for (final level in Level.values)
          Logger.instance.getVerbosityColour(level, 'x'),
      };
      expect(colours.length, Level.values.length);
    });
  });

  group('level functions', () {
    final Map<String, String Function(Object?, {String? tag})> functions = {
      'LOG': (m, {tag}) => log(m, tag: tag, showTimestamp: false),
      'WARN': (m, {tag}) => warn(m, tag: tag, showTimestamp: false),
      'PASS': (m, {tag}) => pass(m, tag: tag, showTimestamp: false),
      'FAIL': (m, {tag}) => fail(m, tag: tag, showTimestamp: false),
      'DEBUG': (m, {tag}) => debug(m, tag: tag, showTimestamp: false),
      'TRACE': (m, {tag}) => trace(m, tag: tag, showTimestamp: false),
      'DEV': (m, {tag}) => dev(m, tag: tag, showTimestamp: false),
    };

    for (final entry in functions.entries) {
      test('${entry.key.toLowerCase()} prints and gives back its line', () {
        late String returned;
        final lines = captured(() => returned = entry.value('msg'));
        expect(lines, [returned]);
        expect(returned.plain, '${entry.key.padRight(10)}| msg');
      });
    }

    test('tags work on the level functions', () {
      final lines = captured(() => warn('m', tag: 'db', showTimestamp: false));
      expect(lines.single.plain, 'DB        | m');
    });
  });

  group('verbose', () {
    test('is silent while debugMode is off', () {
      final List<String> heard = [];
      Logger.instance.listeners.add(heard.add);
      Logger.instance.onLog = heard.add;

      late String returned;
      final lines = captured(() => returned = verbose('hidden'));
      expect(lines, isEmpty);
      expect(heard, isEmpty);
      expect(returned, '');
    });

    test('prints once debugMode is on', () {
      Logger.instance.debugMode = true;
      late String returned;
      final lines = captured(
        () => returned = verbose('shown', showTimestamp: false),
      );
      expect(lines, [returned]);
      expect(returned.plain, 'VERBOSE   | shown');
    });

    test('takes a tag like the other levels', () {
      Logger.instance.debugMode = true;
      final lines = captured(
        () => verbose('m', tag: 'cache', showTimestamp: false),
      );
      expect(lines.single.plain, 'CACHE     | m');
    });

    test('stops again when debugMode is turned off', () {
      Logger.instance.debugMode = true;
      captured(() => verbose('a'));
      Logger.instance.debugMode = false;
      expect(captured(() => verbose('b')), isEmpty);
    });

    test('the other levels ignore debugMode', () {
      expect(Logger.instance.debugMode, isFalse);
      expect(captured(() => debug('still here')), hasLength(1));
      expect(captured(() => dev('still here')), hasLength(1));
    });
  });

  group('Logger.start', () {
    test('starts with debug mode off and timestamps on', () {
      final logger = Logger.start();
      expect(logger.debugMode, isFalse);
      expect(logger.showTimestampInOutput, isTrue);
      expect(logger.onLog, isNull);
    });

    test('gives back the one shared logger', () {
      expect(Logger.start(), same(Logger.instance));
    });

    test('sets every setting it is given', () {
      final List<String> heard = [];
      Logger.start(debugMode: true, showTimestamp: false, onLog: heard.add);
      expect(Logger.instance.debugMode, isTrue);
      expect(Logger.instance.showTimestampInOutput, isFalse);

      final lines = captured(() => verbose('v'));
      expect(lines.single.plain, 'VERBOSE   | v');
      expect(heard, lines);
    });

    test('puts settings left out back to their defaults', () {
      Logger.start(debugMode: true, showTimestamp: false, onLog: (_) {});
      Logger.start();
      expect(Logger.instance.debugMode, isFalse);
      expect(Logger.instance.showTimestampInOutput, isTrue);
      expect(Logger.instance.onLog, isNull);
    });

    test('keeps listeners, so open log files keep working', () {
      final List<String> heard = [];
      Logger.instance.listeners.add(heard.add);
      Logger.start(debugMode: true);
      captured(() => log('kept'));
      expect(heard, hasLength(1));
    });
  });

  group('the CLI --verbose flag', () {
    /// Runs a tiny CLI with [args] and gives back what its run printed.
    Future<List<String>> runCli(List<String> args) async {
      final List<String> lines = [];
      final cli = CLI(
        name: 't',
        commands: [
          Command(
            name: 'go',
            run: (input) => lines.addAll(
              captured(() => verbose('detail', showTimestamp: false)),
            ),
          ),
        ],
        run: (input) => lines.addAll(
          captured(() => verbose('detail', showTimestamp: false)),
        ),
      );
      await cli.start(args);
      return lines;
    }

    test('without it verbose messages stay hidden', () async {
      expect(await runCli([]), isEmpty);
      expect(Logger.instance.debugMode, isFalse);
    });

    test('--verbose shows them', () async {
      final lines = await runCli(['--verbose']);
      expect(lines.single.plain, 'VERBOSE   | detail');
      expect(Logger.instance.debugMode, isTrue);
    });

    test('-v shows them too', () async {
      expect(await runCli(['-v']), hasLength(1));
    });

    test('works on a sub-command', () async {
      expect(await runCli(['go', '--verbose']), hasLength(1));
    });

    test('leaving it out keeps debug mode set in code', () async {
      Logger.start(debugMode: true);
      expect(await runCli([]), hasLength(1));
    });
  });

  group('LogFile', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('cmdline_log_'));
    tearDown(() => dir.deleteSync(recursive: true));

    String pathOf(String name) => '${dir.path}${Platform.pathSeparator}$name';
    List<String> linesOf(String path) =>
        File(path).readAsStringSync().plain.trim().split('\n');

    test('saves every log line to the file', () {
      final path = pathOf('run.log');
      final file = LogFile(path);
      captured(() {
        log('one', showTimestamp: false);
        warn('two', showTimestamp: false);
      });
      file.close();
      expect(linesOf(path), ['LOG       | one', 'WARN      | two']);
    });

    test('saves plain text, or colours too with includeAnsi', () {
      final plain = LogFile(pathOf('plain.log'));
      final styled = LogFile(pathOf('styled.log'), includeAnsi: true);
      final line = captured(() => fail('bad')).single;
      plain.close();
      styled.close();
      expect(line, isNot(line.plain));
      expect(plain.file.readAsStringSync(), '${line.plain}\n');
      expect(styled.file.readAsStringSync(), '$line\n');
    });

    test('openNow off waits for open', () {
      final file = LogFile(pathOf('run.log'), openNow: false);
      captured(() => log('early', showTimestamp: false));
      expect(file.isOpen, isFalse);
      expect(file.file.existsSync(), isFalse);
      file.open();
      captured(() => log('saved', showTimestamp: false));
      file.close();
      expect(linesOf(file.path), ['LOG       | saved']);
    });

    test('opening twice saves once, and reopening keeps old lines', () {
      final file = LogFile(pathOf('run.log'), append: false)..open();
      captured(() => log('one', showTimestamp: false));
      file.close();
      file.open();
      captured(() => log('two', showTimestamp: false));
      file.close();
      expect(linesOf(file.path), ['LOG       | one', 'LOG       | two']);
    });

    test('remembers its path', () {
      final path = pathOf('run.log');
      final file = LogFile(path);
      expect(file.path, path);
      file.close();
    });

    test('creates missing folders', () {
      final path = pathOf('a${Platform.pathSeparator}b${Platform.pathSeparator}run.log');
      final file = LogFile(path);
      captured(() => log('deep'));
      file.close();
      expect(File(path).existsSync(), isTrue);
    });

    test('adds to the end of an existing file by default', () {
      final path = pathOf('run.log');
      File(path).writeAsStringSync('old\n');
      final file = LogFile(path);
      captured(() => log('new', showTimestamp: false));
      file.close();
      expect(linesOf(path), ['old', 'LOG       | new']);
    });

    test('empties the file first with append off', () {
      final path = pathOf('run.log');
      File(path).writeAsStringSync('old\n');
      final file = LogFile(path, append: false);
      captured(() => log('new', showTimestamp: false));
      file.close();
      expect(linesOf(path), ['LOG       | new']);
    });

    test('stops saving after close', () {
      final path = pathOf('run.log');
      final file = LogFile(path);
      captured(() => log('saved', showTimestamp: false));
      file.close();
      final lines = captured(() => log('console only'));
      expect(lines, hasLength(1));
      expect(linesOf(path), ['LOG       | saved']);
      expect(Logger.instance.listeners, isEmpty);
    });

    test('closing twice is harmless', () {
      final file = LogFile(pathOf('run.log'));
      expect(file.isOpen, isTrue);
      file.close();
      expect(file.isOpen, isFalse);
      expect(file.close, returnsNormally);
    });

    test('two files can be open at once, and closed apart', () {
      final first = pathOf('first.log');
      final second = pathOf('second.log');
      final a = LogFile(first);
      final b = LogFile(second);
      captured(() => log('both', showTimestamp: false));
      a.close();
      captured(() => log('second only', showTimestamp: false));
      b.close();
      expect(linesOf(first), ['LOG       | both']);
      expect(linesOf(second), ['LOG       | both', 'LOG       | second only']);
    });

    test('saves verbose lines only in debug mode', () {
      final path = pathOf('run.log');
      final file = LogFile(path);
      captured(() {
        verbose('hidden', showTimestamp: false);
        Logger.instance.debugMode = true;
        verbose('shown', showTimestamp: false);
      });
      file.close();
      expect(linesOf(path), ['VERBOSE   | shown']);
    });

    test('also gets the spinner\'s final line', () {
      final path = pathOf('run.log');
      final file = LogFile(path);
      Terminal.use(MockTerminal(interactive: false), () {
        captured(() {
          Logger.instance.startSpinner('working');
          Logger.instance.stopSpinner('done');
        });
      });
      file.close();
      expect(linesOf(path).single, endsWith('PASS      | done'));
    });
  });

  group('spinner', () {
    test('without a live terminal only the final line is printed', () {
      Terminal.use(MockTerminal(interactive: false), () {
        final lines = captured(() {
          Logger.instance.startSpinner('working');
          expect(Logger.instance.isSpinning, isTrue);
          Logger.instance.stopSpinner();
        });
        expect(Logger.instance.isSpinning, isFalse);
        expect(lines.single.plain, endsWith('PASS      | working'));
      });
    });

    test('stop takes a message and a level', () {
      Terminal.use(MockTerminal(interactive: false), () {
        final lines = captured(() {
          Logger.instance.startSpinner('working');
          Logger.instance.stopSpinner('broke', Level.fail);
        });
        expect(lines.single.plain, endsWith('FAIL      | broke'));
      });
    });

    test('stopping with no spinner does nothing', () {
      final lines = captured(() => Logger.instance.stopSpinner('nothing'));
      expect(lines, isEmpty);
      expect(Logger.instance.isSpinning, isFalse);
    });

    test('starting again replaces the old spinner', () {
      Terminal.use(MockTerminal(interactive: false), () {
        final lines = captured(() {
          Logger.instance.startSpinner('first');
          Logger.instance.startSpinner('second');
          Logger.instance.stopSpinner();
          Logger.instance.stopSpinner();
        });
        expect(lines.single.plain, endsWith('| second'));
      });
    });
  });

  group('write and writeln', () {
    test('give back what they wrote as text', () {
      expect(write(''), '');
      expect(writeln(''), '');
      expect(write(null), 'null');
    });
  });

  group('web library', () {
    test('compiles to JavaScript with logging in it', () async {
      final tmp = Directory.systemTemp.createTempSync('cmdline_web_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final source = File('${tmp.path}${Platform.pathSeparator}main.dart')
        ..writeAsStringSync('''
import 'package:cmdline/cmdline_web.dart';

void main() {
  Logger.start(debugMode: true);
  Logger.instance.listeners.add((line) {});
  log('hello');
  verbose('detail');
}
''');
      final result = await Process.run(Platform.resolvedExecutable, [
        'compile',
        'js',
        '--packages=${File('.dart_tool/package_config.json').absolute.path}',
        source.path,
        '-o',
        '${tmp.path}${Platform.pathSeparator}main.js',
      ]);
      expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    }, timeout: const Timeout(Duration(minutes: 2)));
  });
}
