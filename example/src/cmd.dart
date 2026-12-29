import 'dart:io';

import 'package:cmdline/cmdline.dart';

import 'section.dart';

Future<void> main() async {
  await CmdDemo.all();
  exit(0);
}

/// Demos for the `CMD` helpers: drawing, files, paths, shell commands,
/// processes, downloads and prompts.
class CmdDemo {
  const CmdDemo._();

  /// Runs every demo that doesn't need you to type anything.
  static Future<void> all() async {
    await section('Boxes and tables', draw);
    await section('Paths', paths);
    await section('Files', files);
    await section('System', system);
    await section('Shell commands', shell);
    await section('Terminal folder', terminalFolder);
    await section('Processes', processes);
    await section('Download', fetch);
  }

  /// Runs every demo that asks you things or hands over the keyboard.
  ///
  /// Needs a real terminal for the arrow-key menu, hidden typing and the
  /// interactive command.
  static Future<void> interactive() async {
    await section('Prompts', prompts);
    await section('Interactive command', interactiveCommand);
    await section('Default app', open);
  }

  /// Shows a box and a table, with styled cells that still line up.
  static void draw() {
    final theme = AnsiTheme.current;
    AnsiTheme.say(
      Widgets.box('Boxes fit their text,\neven ${'styled'.bold.italic} text.'),
    );
    AnsiTheme.say(Widgets.box('With a title', title: 'Title'));
    AnsiTheme.say(
      Widgets.table(
        [
          ['fs.dart', 'Files and paths', 489],
          ['prompt.dart', 'Prompts', 230],
          ['net.dart', 'Downloads'.foreground(theme.highlight), 98],
        ],
        header: ['File', 'Area', 'Lines'],
        rightAligned: {2},
      ),
    );

    heading('padPlain pads by what you see, not by escape codes');
    for (final word in [
      'plain',
      'bold'.bold,
      'sky'.foreground(AnsiPalette.sky),
    ]) {
      AnsiTheme.say(
        '[${Widgets.padPlain(word, 8)}] [${Widgets.padPlain(word, 8, right: true)}]',
      );
    }
  }

  /// Builds and takes apart a few paths.
  static void paths() {
    final file = FS.joinAll([
      FS.homeDirectory,
      'projects',
      'app',
      'lib',
      'main.dart',
    ]);
    showCalls([
      ['joinAll', file],
      ['join', FS.join('lib', 'src', 'app.dart')],
      ['basename', FS.basename(file)],
      ['basenameWithoutExtension', FS.basenameWithoutExtension(file)],
      ['fileExtension', FS.fileExtension(file)],
      ['dirname', FS.dirname(file)],
      [
        'normalize',
        FS.normalize(FS.joinAll(['a', '..', 'b', '.', 'c'])),
      ],
      ['isAbsolute', FS.isAbsolute(file)],
      ['absolute', FS.absolute('lib')],
      ['split', FS.split(FS.join('lib', 'src', 'app.dart'))],
      ['relative', FS.relative(FS.join('lib', 'a.dart'), from: 'test')],
      ['isWithin', FS.isWithin(FS.homeDirectory, file)],
      ['equals', FS.equals('lib', FS.join('lib', 'src', '..'))],
      ['setExtension', FS.setExtension(file, '.js')],
      ['toUri', FS.toUri(file)],
      ['homeDirectory', FS.homeDirectory],
      ['pwd', FS.pwd],
      ['globToRegExp', FS.globToRegExp('**/*.dart').pattern],
    ]);
  }

  /// Builds a small folder, shows it as a tree, searches it, then cleans up.
  static Future<void> files() async {
    final dir = tempFolder('cmdline_demo_');
    String at(String a, [String? b, String? c]) => FS.join(dir, a, b, c);
    try {
      writeFile(at('lib', 'main.dart'), 'void main() {}');
      writeFile(at('lib', 'src', 'helper.dart'), '// helper');
      writeFile(at('README.md'), '# Demo\nMore text\n');
      FS.touch(at('build', 'out.txt'));
      FS.createDir(at('empty'));
      FS.copy(at('README.md'), at('docs', 'README.md'));
      FS.copyTree(at('lib'), at('backup'));
      FS.moveTree(at('backup'), at('old'));
      FS.move(at('build', 'out.txt'), at('build', 'result.txt'));

      FS.showTree(dir);

      final found = await FS.find('*.dart', workingDirectory: dir).toList();
      log('find("*.dart") found ${found.length} files:');
      for (final file in found) {
        AnsiTheme.say(
          '  ${AnsiTheme.current.pointer} ${FS.basename(file)}'.dim,
        );
      }

      final changed = FS.replace(at('README.md'), 'Demo', 'Demo project');
      showCalls([
        ['replace("Demo", ...)', '$changed place(s) changed'],
        ['exists(README.md)', FS.exists(at('README.md'))],
        ['isFile(lib)', FS.isFile(at('lib'))],
        ['isDirectory(lib)', FS.isDirectory(at('lib'))],
        ['isLink(lib)', FS.isLink(at('lib'))],
        ['fileLength(README.md)', '${FS.fileLength(at('README.md'))} bytes'],
        ['lastModified(README.md)', FS.lastModified(at('README.md'))],
      ]);

      heading('Mistakes give a FileError');
      try {
        FS.copy(at('README.md'), at('docs', 'README.md'));
      } on FileError catch (error) {
        AnsiTheme.say(error.styled);
      }
      FS.tryDeleteFile(at('not-there.txt'));
      log('tryDeleteFile and tryDeleteDir never throw');
    } finally {
      FS.deleteDir(dir);
    }
  }

  /// Finds programs on the PATH and checks for admin rights.
  static Future<void> system() async {
    showCalls([
      ['findProgram("dart")', await CMD.findProgram('dart') ?? 'not found'],
      ['findProgram("git")', await CMD.findProgram('git') ?? 'not found'],
      [
        'findProgram("no-such-tool")',
        await CMD.findProgram('no-such-tool') ?? 'not found',
      ],
      ['nextToScript("tool.exe")', CMD.nextToScript('tool.exe')],
      ['isPrivilegedUser()', await CMD.isPrivilegedUser()],
      ['quoteWrap("it\'s")', CMD.quoteWrap("it's")],
    ]);
  }

  /// Runs shell scripts, reads their results, and handles a failure.
  static Future<void> shell() async {
    // Each line runs in turn and is shown as "$ command" first.
    await run('''
      # Comments are skipped.
      dart --version
      git --version
    ''');

    final quiet = Shell(verbose: false, throwOnError: false);
    final [branch] = await quiet.run('git branch --show-current');
    log('Git branch: ${branch.ok ? branch.output.trim() : '(not a repo)'}');

    final [listing] = await quiet.run(
      Platform.isWindows ? 'Get-ChildItem -Name' : 'ls',
    );
    log('This folder has ${listing.lines.length} entries');

    final results = await quiet.run('''
      exit 3
      echo "still runs, because throwOnError is off"
    ''');
    log(
      'The failing command gave exit code ${results.first.exitCode} '
      '(ok: ${results.first.ok}), and ${results.length} lines ran',
    );

    try {
      await Shell(verbose: false).run('exit 3');
    } on ShellException catch (error) {
      warn('Caught ShellException: $error');
    }

    final words = ['git', 'commit', '-m', "It's done"];
    showCalls([
      ['shellJoin(words)', shellJoin(words)],
      ['shellSplit(shellJoin(words))', shellSplit(shellJoin(words))],
      [
        'shellArgument(r"C:\\My Files", shell: cmd)',
        shellArgument(r'C:\My Files', shell: TerminalShell.cmd),
      ],
    ]);
  }

  /// Shows that a `cd` carries over, and moving with `cd`/`pushd`/`popd`.
  static Future<void> terminalFolder() async {
    final shell = Shell(verbose: false);
    await shell.run('cd ${shellArgument(Directory.systemTemp.path)}');
    log('After cd, commands run in: ${shell.path}');

    final home = shell.pushd('~');
    log('pushd ~ gives a Shell in: ${home.path}');
    log('popd goes back to: ${home.popd().path}');

    if (Platform.isWindows) {
      final viaCmd = Shell(
        shell: TerminalShell.cmd,
        workingDirectory: shell.path,
        verbose: false,
      );
      final [folder] = await viaCmd.run('cd');
      log('cmd agrees: ${folder.output.trim()}');
    }
  }

  /// Starts a program, reads its output, and stops one that runs too long.
  static Future<void> processes() async {
    final dart = await Process.start('dart', ['--version'], runInShell: true);
    await dart.closeInput();
    final (lines, errors) = await (
      dart.stdout.lines.toList(),
      dart.stderr.text,
    ).wait;
    final said = [...lines, errors.trim()].where((line) => line.isNotEmpty);
    log('dart said: ${said.join(' ')}');
    log('It finished ok: ${await dart.ok}');

    final slow = Platform.isWindows
        ? await Process.start('ping', ['-n', '30', '127.0.0.1'])
        : await Process.start('sleep', ['30']);
    final code = await slow.waitFor(const Duration(seconds: 1));
    log(
      code == null
          ? 'waitFor: the slow program was stopped after 1 second'
          : 'waitFor: the slow program finished with $code',
    );
  }

  /// Downloads a small file with a progress bar, then shows it.
  static Future<void> fetch() async {
    final dir = tempFolder('cmdline_fetch_');
    try {
      final saveTo = FS.join(dir, 'VERSION.json');
      await Net.fetch(
        'https://storage.googleapis.com/dart-archive/channels/stable/release/latest/VERSION',
        saveTo,
      );
      AnsiTheme.say(
        Widgets.box(
          File(saveTo).readAsStringSync().trim(),
          title: 'Latest Dart',
        ),
      );
    } finally {
      FS.deleteDir(dir);
    }
  }

  /// Asks a few questions and shows the answers in a box.
  ///
  /// Needs a real terminal for the arrow-key menu and hidden typing.
  static void prompts() {
    final name = Prompts.ask('Project name', defaultValue: 'my_app');
    final port = Prompts.ask(
      'Port',
      defaultValue: '8080',
      validator: (answer) =>
          int.tryParse(answer) == null ? 'Type a number' : null,
    );
    final secret = Prompts.ask('Password', hidden: true, required: false);
    final colour = Prompts.menu('Favourite colour', [
      'Red',
      'Green',
      'Blue',
      'Purple',
    ], defaultOption: 'Green');
    final file = Prompts.menu('Pick a file', [
      'lib/main.dart',
      'lib/src/app.dart',
      'test/app_test.dart',
    ], format: FS.basename);
    final save = Prompts.confirm('Save these settings?', defaultValue: true);

    AnsiTheme.say(
      Widgets.box(
        [
          'Name:     ${name.bold}',
          'Port:     $port',
          'Password: ${'*' * secret.length}',
          'Colour:   $colour',
          'File:     $file',
          'Saved:    ${save ? 'yes' : 'no'}',
        ].join('\n'),
        title: 'Answers',
      ),
    );
  }

  /// Hands the keyboard to a shell command that asks a question.
  static Future<void> interactiveCommand() async {
    final command = Platform.isWindows
        ? r'$name = Read-Host "Type your name"; Write-Host "Hello, $name"'
        : r'printf "Type your name: "; read name; echo "Hello, $name"';
    await Shell(interactive: true, commandVerbose: false).run(command);
  }

  /// Opens a web page in the browser, if you say yes.
  static Future<void> open() async {
    if (Prompts.confirm(
      'Open dart.dev in your browser?',
      defaultValue: false,
    )) {
      await CMD.openWithDefaultApp('https://dart.dev');
      pass('Opened dart.dev');
    } else {
      log('Skipped opening the browser');
    }
  }
}
