import 'dart:io';

import 'package:cmdline/cmd.dart';
import 'package:test/test.dart';

/// PowerShell on Windows, `sh` everywhere else.
final _kind = Platform.isWindows ? TerminalShell.powershell : TerminalShell.sh;
final _ps = _kind == TerminalShell.powershell;

/// A quiet shell for tests, so their output stays readable.
Shell _shell({
  bool throwOnError = true,
  String? workingDirectory,
  Map<String, String>? environment,
}) => Shell(
  shell: _kind,
  verbose: false,
  throwOnError: throwOnError,
  workingDirectory: workingDirectory,
  environment: environment,
);

void main() {
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('cmdline_shell_test_');
    Directory(FS.join(temp.path, 'sub')).createSync();
  });

  tearDown(() {
    try {
      temp.deleteSync(recursive: true);
    } catch (_) {
      // A leftover temp folder is harmless.
    }
  });

  group('run', () {
    test('runs each line and skips comments', () async {
      final results = await _shell().run('''
        # A comment
        echo one

        echo two
      ''');
      expect(results, hasLength(2));
      expect(results.map((result) => result.output.trim()), ['one', 'two']);
    });

    test('stops at the first failure and throws ShellException', () async {
      final shell = _shell();
      await expectLater(
        shell.run('echo first\nexit 3\necho never'),
        throwsA(
          isA<ShellException>()
              .having((error) => error.command, 'command', 'exit 3')
              .having((error) => error.result.exitCode, 'exitCode', 3),
        ),
      );
    });

    test('ShellException is a ProcessFailed', () async {
      await expectLater(_shell().run('exit 1'), throwsA(isA<ProcessFailed>()));
    });

    test('runs every line when throwOnError is off', () async {
      final results = await _shell(throwOnError: false)
          .run('exit 3\necho after');
      expect(results, hasLength(2));
      expect(results.first.exitCode, 3);
      expect(results.last.output.trim(), 'after');
    });

    test('a cd carries over to later lines and later runs', () async {
      final shell = _shell(workingDirectory: temp.path);
      final pwd = _ps ? '(Get-Location).Path' : 'pwd';
      final results = await shell.run('cd sub\n$pwd');
      expect(FS.basename(results.last.output.trim()), 'sub');
      expect(FS.basename(shell.path), 'sub');

      await shell.run('cd ..');
      expect(FS.basename(shell.path), FS.basename(temp.path));
    });

    test('commands see the environment', () async {
      final shell = _shell(environment: {'CMDLINE_TEST': 'hello'});
      final [result] = await shell.run(
        _ps ? r'echo $env:CMDLINE_TEST' : r'echo "$CMDLINE_TEST"',
      );
      expect(result.output.trim(), 'hello');
    });

    test('keeps a command that continues over lines together', () async {
      final continued = await _shell().run(
        _ps ? 'echo a `\n  b' : 'echo a \\\n  b',
      );
      expect(continued, hasLength(1));
      expect(continued.single.lines, contains(contains('b')));

      final piped = await _shell().run(
        _ps
            ? r'echo hi |'
                  '\n'
                  r'  ForEach-Object { $_.ToUpper() }'
            : 'echo hi |\n  tr a-z A-Z',
      );
      expect(piped.single.output.trim(), 'HI');

      final block = await _shell().run(
        _ps ? '& {\n  echo 1\n  echo 2\n}' : '{\n  echo 1\n  echo 2\n}',
      );
      expect(block.single.lines, ['1', '2']);
    });

    test('works with cmd', () async {
      final shell = Shell(
        shell: TerminalShell.cmd,
        verbose: false,
        workingDirectory: temp.path,
      );
      final results = await shell.run('cd sub\ncd');
      expect(FS.basename(results.last.output.trim()), 'sub');
    }, skip: Platform.isWindows ? false : 'cmd is only on Windows');
  });

  group('runSync', () {
    test('gives the same results as run', () async {
      const script = 'echo one\necho two';
      final async = await _shell().run(script);
      final sync = _shell().runSync(script);
      expect(
        sync.map((result) => result.output),
        async.map((result) => result.output),
      );
    });

    test('throws ShellException too', () {
      expect(() => _shell().runSync('exit 2'), throwsA(isA<ShellException>()));
    });
  });

  group('cd, pushd and popd', () {
    test('give back new shells and leave the original alone', () {
      final shell = _shell(workingDirectory: temp.path);
      final sub = shell.cd('sub');
      expect(FS.basename(sub.path), 'sub');
      expect(shell.path, temp.path);

      final pushed = shell.pushd('sub');
      expect(FS.basename(pushed.path), 'sub');
      expect(pushed.popd(), same(shell));
    });

    test('reject folders that do not exist, and popd without pushd', () {
      final shell = _shell(workingDirectory: temp.path);
      expect(() => shell.cd('missing'), throwsArgumentError);
      expect(shell.popd, throwsStateError);
    });

    test('~ is the home folder', () {
      expect(_shell().cd('~').path, FS.absolute(FS.homeDirectory));
    });
  });

  test('kill stops a running script early', () async {
    final shell = _shell(throwOnError: false);
    final watch = Stopwatch()..start();
    final running = shell.run(
      _ps ? 'Start-Sleep -Seconds 30\necho never' : 'sleep 30\necho never',
    );
    while (!shell.kill()) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    final results = await running;
    expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
    expect(results, hasLength(1));
    expect(results.single.ok, isFalse);
  });

  test('runExecutableArguments runs a program without a shell', () async {
    final result = await _shell().runExecutableArguments('dart', ['--version']);
    expect(result.ok, isTrue);
    expect('${result.output}${result.errors}', contains('Dart'));
  });

  group('shellSplit and shellJoin', () {
    const awkward = [
      'plain',
      'with space',
      "it's",
      'say "hi"',
      r'$HOME',
      '',
      r'C:\dir\file',
      'a`b',
      'x^y',
      'back\\slash',
      '100%',
    ];

    for (final kind in TerminalShell.values) {
      test('round-trip in ${kind.name}', () {
        expect(
          shellSplit(shellJoin(awkward, shell: kind), shell: kind),
          awkward,
        );
      });
    }

    test('leave safe words alone', () {
      for (final kind in TerminalShell.values) {
        expect(shellArgument('build/app.exe', shell: kind), 'build/app.exe');
      }
    });

    test('split like the shell would', () {
      expect(shellSplit("git commit -m 'Fix it'", shell: TerminalShell.bash), [
        'git',
        'commit',
        '-m',
        'Fix it',
      ]);
      expect(shellSplit(r'echo "a \"b\"" c\ d', shell: TerminalShell.sh), [
        'echo',
        'a "b"',
        'c d',
      ]);
      expect(shellSplit("echo 'it''s' `\"x", shell: TerminalShell.powershell), [
        'echo',
        "it's",
        '"x',
      ]);
      expect(shellSplit('dir "C:\\My Files" /b', shell: TerminalShell.cmd), [
        'dir',
        r'C:\My Files',
        '/b',
      ]);
    });
  });
}
