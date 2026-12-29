import 'dart:convert';
import 'dart:io';

import 'package:cmdline/cmdline.dart';

export 'package:cmdline/src/cmd/fs.dart';
export 'package:cmdline/src/cmd/net.dart';

/// Runs programs, opens terminals and restarts your app.
///
/// Every helper is static, so call them on the class itself:
///
/// * [findProgram] and [nextToScript] locate programs to run.
/// * [isPrivilegedUser] and [withPrivileges] check for and get admin rights.
/// * [runInNewTab], [runInNewWindow], [openInNewTab] and [openInNewWindow]
///   open terminals.
/// * [openWithDefaultApp] opens a file, folder or web address.
///
/// For files and paths see [FS], and for downloads see [Net].
///
/// ```dart
/// final git = await CMD.findProgram('git');
/// if (git == null) fail('Git is not installed');
/// ```
///
/// {@category cmd}
class CMD {
  const CMD._();

  /// Whether your app is running as administrator (Windows) or root (Mac and
  /// Linux).
  ///
  /// Checked again on every call: on Windows by running `net session`, which
  /// only works for administrators, and elsewhere by checking that `id -u`
  /// prints 0. Gives back false if the check itself can't be run.
  ///
  /// ```dart
  /// if (!await CMD.isPrivilegedUser()) {
  ///   AnsiTheme.say(AnsiTheme.current.errorLine('Please run this as admin'));
  /// }
  /// ```
  static Future<bool> isPrivilegedUser() async {
    try {
      if (Platform.isWindows) {
        // "net session" only works for administrators.
        final result = await Process.run('net', ['session']);

        return result.exitCode == 0;
      }
      final result = await Process.run('id', ['-u']);

      return result.output.trim() == '0';
    } on ProcessException {
      return false;
    }
  }

  /// Runs your app again as administrator or root, with the same arguments.
  ///
  /// On Windows, Windows asks the user first and the app opens in a new
  /// window (see [openInNewWindow]). Elsewhere it runs through `sudo` in this
  /// terminal. Gives back the new run's exit code; your app should usually
  /// exit with it straight after.
  ///
  /// Does nothing and gives back 0 if [isPrivilegedUser] is already true.
  ///
  /// ```dart
  /// void main(List<String> args) async {
  ///   if (!await CMD.isPrivilegedUser()) exit(await CMD.withPrivileges(args));
  ///   // ... admin work ...
  /// }
  /// ```
  static Future<int> withPrivileges(List<String> arguments) async {
    if (await isPrivilegedUser()) return 0;

    final (program, args) = _selfCommand(arguments);

    if (Platform.isWindows) {
      return openInNewWindow(
        program,
        args: args,
        workingDirectory: FS.pwd,
        asAdmin: true,
        wait: true,
      );
    }

    final process = await Process.start('sudo', [
      program,
      ...args,
    ], mode: ProcessStartMode.inheritStdio);

    return process.exitCode;
  }

  /// Runs your app again in a new terminal tab, with [arguments].
  ///
  /// The tab opens in the current folder and stays open after your app
  /// finishes, so its output can still be read. See [openInNewTab] for how
  /// the tab is opened on each system. To open a separate window instead,
  /// use [runInNewWindow].
  ///
  /// Returns false when no terminal could be opened.
  ///
  /// ```dart
  /// void main(List<String> args) async {
  ///   if (args.contains('--tab')) {
  ///     await CMD.runInNewTab([...args]..remove('--tab'));
  ///     return;
  ///   }
  ///   // ...
  /// }
  /// ```
  static Future<bool> runInNewTab(List<String> arguments) {
    final (program, args) = _selfCommand(arguments);

    return openInNewTab(program, args: args, workingDirectory: FS.pwd);
  }

  /// Runs your app again in a new terminal window, with [arguments].
  ///
  /// Like [runInNewTab], but on Windows it always opens a separate Windows
  /// Terminal window, whatever the user's "new instance behaviour" setting
  /// says. Inside tmux it opens a new tmux window, and elsewhere a new window
  /// of the terminal [openInNewTab] would use. This is what the built-in
  /// `--new-window` flag of a [CLI] does.
  ///
  /// Returns false when no terminal could be opened.
  ///
  /// ```dart
  /// void main(List<String> args) async {
  ///   if (args.contains('--window')) {
  ///     await CMD.runInNewWindow([...args]..remove('--window'));
  ///     return;
  ///   }
  ///   // ...
  /// }
  /// ```
  static Future<bool> runInNewWindow(List<String> arguments) {
    final (program, args) = _selfCommand(arguments);

    return _openTerminal(program, args, FS.pwd, newWindow: true);
  }

  /// Opens [program] in a new terminal tab, which stays open after it ends.
  ///
  /// Where the tab opens depends on the system:
  ///
  /// * Windows: a new Windows Terminal tab running PowerShell 7 (`pwsh`).
  ///   Without Windows Terminal, a new console window opens instead.
  /// * Inside tmux: a new tmux window.
  /// * Otherwise: a new window of the terminal in the `TERMINAL` environment
  ///   variable, or the first one found of x-terminal-emulator,
  ///   gnome-terminal, konsole, xfce4-terminal, kitty, alacritty and xterm.
  ///
  /// [args] are passed to [program] exactly as given, and [workingDirectory]
  /// is the folder it runs in (the current one when left out).
  ///
  /// Returns false when no terminal could be opened.
  ///
  /// ```dart
  /// await CMD.openInNewTab('git', args: ['log'], workingDirectory: 'my_repo');
  /// ```
  static Future<bool> openInNewTab(
    String program, {
    List<String> args = const [],
    String? workingDirectory,
  }) => _openTerminal(program, args, workingDirectory ?? FS.pwd);

  /// Opens [program] in a new terminal tab, or a window when [newWindow].
  ///
  /// [newWindow] only changes Windows Terminal, which otherwise follows the
  /// user's setting for where new tabs go. The other terminals open windows
  /// either way.
  static Future<bool> _openTerminal(
    String program,
    List<String> args,
    String folder, {
    bool newWindow = false,
  }) async {
    if (Platform.isWindows) {
      if (await findProgram('wt.exe') == null) {
        final code = await openInNewWindow(
          program,
          args: args,
          workingDirectory: folder,
        );

        return code == 0;
      }

      // Windows Terminal reads ";" as "and now a new tab", so it is escaped.
      final command = [
        '&',
        quoteWrap(program),
        ...args.map(quoteWrap),
      ].join(' ').replaceAll(';', r'\;');
      await Process.start('wt.exe', [
        // "-w new" opens a separate window instead of a tab in this one.
        if (newWindow) ...['-w', 'new'],
        '-p',
        'pwsh',
        '-d',
        folder,
        'pwsh',
        '-NoExit',
        '-Command',
        command,
      ], mode: ProcessStartMode.detached);

      return true;
    }

    // Run the program, then stay in a shell so the tab doesn't vanish.
    final command = [program, ...args].map(_quoteForBash).join(' ');
    final keepOpen = '$command; exec bash';

    if (Platform.environment.containsKey('TMUX')) {
      final result = await Process.run('tmux', [
        'new-window',
        '-c',
        folder,
        keepOpen,
      ]);

      return result.exitCode == 0;
    }

    final terminal = await _findTerminal();
    if (terminal == null) return false;

    // gnome-terminal wants "--" before the program, the others want "-e".
    final shell = ['bash', '-c', keepOpen];
    await Process.start(
      terminal,
      terminal.endsWith('gnome-terminal') ? ['--', ...shell] : ['-e', ...shell],
      workingDirectory: folder,
      mode: ProcessStartMode.detached,
    );

    return true;
  }

  /// The program and arguments that run this app again with [arguments].
  ///
  /// A compiled app is run directly. When run with `dart` (including
  /// `dart run <package>`, where the script is a `.snapshot` file), the
  /// script and the package settings are passed to `dart` first.
  static (String, List<String>) _selfCommand(List<String> arguments) {
    final program = Platform.resolvedExecutable;
    final name = program.split(Platform.pathSeparator).last.toLowerCase();
    final isDart = name == 'dart' || name == 'dart.exe';
    if (!isDart) return (program, arguments);

    return (
      program,
      [
        for (final arg in Platform.executableArguments)
          if (arg.startsWith('--packages=')) arg,
        Platform.script.toFilePath(),
        ...arguments,
      ],
    );
  }

  /// The terminal app to open new windows in on Mac and Linux.
  ///
  /// The `TERMINAL` environment variable wins; otherwise the first common
  /// terminal found on the PATH. Null when there is none.
  static Future<String?> _findTerminal() async {
    final chosen = Platform.environment['TERMINAL']?.trim() ?? '';
    if (chosen.isNotEmpty) return chosen;

    const terminals = [
      'x-terminal-emulator',
      'gnome-terminal',
      'konsole',
      'xfce4-terminal',
      'kitty',
      'alacritty',
      'xterm',
    ];
    for (final terminal in terminals) {
      if (await findProgram(terminal) != null) return terminal;
    }

    return null;
  }

  /// Wraps [word] in single quotes for bash, so it stays one word as typed.
  ///
  /// A single quote inside becomes `'\''`.
  static String _quoteForBash(String word) =>
      "'${word.replaceAll("'", r"'\''")}'";

  /// The full path of a program on your PATH, or null if it can't be found.
  ///
  /// Uses `where` on Windows and `which` elsewhere. When `where` finds more
  /// than one match, the first file Windows can run (one whose ending is in
  /// `PATHEXT`, like `.exe` or `.bat`) is picked.
  ///
  /// [name] can also be a file path; then its full path is given back if the
  /// file exists.
  ///
  /// ```dart
  /// if (await CMD.findProgram('docker') == null) warn('Docker is not installed');
  /// ```
  static Future<String?> findProgram(String name) async {
    final file = File(name);
    if (file.existsSync()) return file.absolute.path;

    // "where" (Windows) and "which" (Mac and Linux) look through the PATH.
    final finder = Platform.isWindows ? 'where' : 'which';
    final result = await Process.run(finder, [name]);
    if (result.exitCode != 0) return null;

    final found = <String>[];
    for (final line in LineSplitter.split(result.stdout.toString())) {
      if (line.trim().isNotEmpty) found.add(line.trim());
    }
    if (found.isEmpty) return null;

    // On Windows, "where" can also list files Windows can't run, like the
    // "dart" script next to "dart.bat". Pick the first one with an ending
    // such as .exe or .bat.
    if (Platform.isWindows) {
      final endings = (Platform.environment['PATHEXT'] ?? '.EXE;.BAT;.CMD')
          .toLowerCase()
          .split(';');
      for (final path in found) {
        final dot = path.lastIndexOf('.');
        if (dot != -1 && endings.contains(path.substring(dot).toLowerCase())) {
          return path;
        }
      }
    }

    return found.first;
  }

  /// The path of a file in the same folder as the running script.
  ///
  /// Handy for tools you ship next to your code, like `bin/speedtest.exe`.
  /// If the file isn't there, [fileName] is given back as it is, so
  /// `Process.start` tries your PATH instead.
  ///
  /// ```dart
  /// await Process.start(CMD.nextToScript('speedtest.exe'), []);
  /// ```
  static String nextToScript(String fileName) {
    final file = File.fromUri(Platform.script.resolve(fileName));
    if (file.existsSync()) return file.path;

    return fileName;
  }

  /// Opens [program] in its own new window, like double-clicking it.
  ///
  /// Only works on Windows, where it uses PowerShell's `Start-Process`;
  /// anywhere else it throws an [UnsupportedError].
  ///
  /// * [args]: the arguments for the program.
  /// * [workingDirectory]: the folder it runs in.
  /// * [asAdmin]: run it as administrator. Windows asks the user first.
  /// * [wait]: wait for the program to close. Otherwise this returns straight
  ///   away while the program keeps running.
  ///
  /// Returns the program's exit code when [wait] is true, and otherwise 0 if
  /// it opened.
  ///
  /// ```dart
  /// await CMD.openInNewWindow('notepad.exe', args: ['notes.txt'], wait: true);
  /// ```
  static Future<int> openInNewWindow(
    String program, {
    List<String> args = const [],
    String? workingDirectory,
    bool asAdmin = false,
    bool wait = false,
  }) async {
    if (!Platform.isWindows) {
      throw UnsupportedError('openInNewWindow only works on Windows.');
    }

    // PowerShell's Start-Process opens a new window.
    var command = 'Start-Process -FilePath ${quoteWrap(program)}';
    if (workingDirectory != null) {
      command += ' -WorkingDirectory ${quoteWrap(workingDirectory)}';
    }
    if (args.isNotEmpty) {
      command += ' -ArgumentList ${args.map(quoteWrap).join(',')}';
    }
    if (asAdmin) command += ' -Verb RunAs';
    if (wait) {
      // -PassThru gives back the program, so its exit code can be passed on.
      command = '\$p = $command -Wait -PassThru; exit \$p.ExitCode';
    }

    final result = await Process.run('powershell', [
      '-NoProfile',
      '-Command',
      command,
    ]);

    return result.exitCode;
  }

  /// Opens a file, folder or web address with its usual app.
  ///
  /// Like double-clicking it: a `.txt` file opens in your text editor and a
  /// web address opens in your browser. Uses `Start-Process` on Windows,
  /// `open` on Mac and `xdg-open` on Linux.
  ///
  /// ```dart
  /// await CMD.openWithDefaultApp('https://pub.dev/packages/cmdline');
  /// ```
  static Future<void> openWithDefaultApp(String target) async {
    if (Platform.isWindows) {
      await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        'Start-Process ${quoteWrap(target)}',
      ]);
    } else if (Platform.isMacOS) {
      await Process.run('open', [target]);
    } else {
      await Process.run('xdg-open', [target]);
    }
  }

  /// Wraps [text] in single quotes for PowerShell.
  ///
  /// Any single quote inside is doubled, so it stays plain text.
  ///
  /// ```dart
  /// CMD.quoteWrap("it's here"); // 'it''s here'
  /// ```
  static String quoteWrap(String text) => "'${text.replaceAll("'", "''")}'";
}

/// Waits for [seconds], which can include a fraction.
///
/// A shorter way to write [Future.delayed]. The fraction is rounded up to
/// the next millisecond.
///
/// ```dart
/// await delay(0.25); // a quarter of a second
/// ```
///
/// {@category cmd}
Future<void> delay(double seconds) async {
  final int _seconds = seconds.floor();
  final int _milliseconds = ((seconds - _seconds) * 1000).ceil();
  return Future.delayed(
    Duration(milliseconds: _milliseconds, seconds: _seconds),
  );
}
