import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cmdline/cmdline.dart';

/// The shells a [Shell] can run commands in.
///
/// {@category cmd}
enum TerminalShell {
  /// PowerShell. Uses PowerShell 7 (`pwsh`) if it is installed
  powershell,

  /// The Windows Command Prompt (`cmd`).
  cmd,

  /// Bash, on Mac and Linux (or Git Bash / WSL on Windows).
  bash,

  /// The basic POSIX shell (`/bin/sh`) on Mac and Linux.
  sh,
}

/// Runs scripts as if you typed them into a terminal, line by line.
///
/// Each command goes to a real shell (PowerShell on Windows by default), so
/// you can use anything you would type yourself: pipes, variables, `cd`,
/// cmdlets and so on. What it prints shows up in your terminal as it
/// happens, and you also get it back to read.
///
/// A script can have many lines. Each one runs in turn and gives back its
/// own [ProcessResult]. Lines starting with `#` are comments. By default the
/// script stops at the first line that fails and throws a [ShellException].
///
/// The folder is remembered between lines and between calls, just like a
/// terminal window, so a `cd` carries over:
///
/// ```dart
/// final shell = Shell();
/// await shell.run('''
///   # Build the docs, then look at them.
///   cd doc
///   dart doc ..
///   Get-ChildItem api
/// ''');
///
/// final quiet = Shell(verbose: false, throwOnError: false);
/// final [status] = await quiet.run('git status --short');
/// if (status.ok) print(status.lines);
///
/// await Shell(shell: TerminalShell.cmd).run('dir /b');
/// ```
///
/// A command that carries on over more lines is kept together and sent as
/// one. That covers a line ending in the shell's continuation character
/// (`` ` `` for PowerShell, `^` for cmd, `\` for sh and bash), a line ending
/// in `|`, `&&` or `||`, and an unclosed `{` (or `(` in PowerShell and cmd).
///
/// Variables you set (like `$env:NAME = 'x'`) only last for that one
/// command, since each command gets a fresh shell. Use [environment] for
/// variables every command should see.
///
/// [cd], [pushd] and [popd] give back a new [Shell] in another folder,
/// leaving this one where it is.
///
/// {@category cmd}
class Shell {
  /// The shell used when a [Shell] isn't given one.
  ///
  /// Starts as [TerminalShell.powershell].
  static TerminalShell defaultShell = TerminalShell.powershell;

  /// The shell every command runs in.
  final TerminalShell shell;

  /// Extra environment variables every command sees.
  final Map<String, String>? environment;

  /// Whether commands also see your app's own environment variables.
  final bool includeParentEnvironment;

  /// Whether a failing line stops the script with a [ShellException].
  ///
  /// When off, every line runs and the failures are just in the results.
  final bool throwOnError;

  /// Whether to print what commands print, as they run.
  ///
  /// Turn it off to only read the results.
  final bool verbose;

  /// Whether to print each command (as `$ command`) before running it.
  ///
  /// Defaults to [verbose].
  final bool commandVerbose;

  /// Whether to print the `#` comment lines of a script.
  final bool commentVerbose;

  /// Whether to hand your keyboard and terminal over to each command.
  ///
  /// For things that ask questions or take over the screen (like `ssh`,
  /// `vim` or `Read-Host`). Results then have empty output, because it went
  /// straight to the terminal.
  ///
  /// Without it, commands can't read typed input, so anything that asks a
  /// question gets no answer instead of waiting forever.
  final bool interactive;

  /// The Shell [pushd] came from, which [popd] goes back to.
  final Shell? _parent;

  String _path;
  Process? _running;
  bool _killed = false;

  /// A shell that runs scripts in [workingDirectory].
  ///
  /// * [shell]: the shell to use. Defaults to [defaultShell].
  /// * [workingDirectory]: where the first command starts. Defaults to the
  ///   folder your app is working in. It must exist.
  /// * [environment] and [includeParentEnvironment]: the environment
  ///   variables commands see.
  /// * [throwOnError], [verbose], [commandVerbose], [commentVerbose] and
  ///   [interactive]: see each property.
  Shell({
    TerminalShell? shell,
    String? workingDirectory,
    this.environment,
    this.includeParentEnvironment = true,
    this.throwOnError = true,
    this.verbose = true,
    bool? commandVerbose,
    this.commentVerbose = false,
    this.interactive = false,
  }) : shell = shell ?? defaultShell,
       commandVerbose = commandVerbose ?? verbose,
       _parent = null,
       _path = _existingFolder(
         FS.absolute(workingDirectory ?? Directory.current.path),
         'workingDirectory',
       );

  /// A copy of [other] that starts in [path], going back to [parent].
  Shell._copy(Shell other, String path, Shell? parent)
    : shell = other.shell,
      environment = other.environment,
      includeParentEnvironment = other.includeParentEnvironment,
      throwOnError = other.throwOnError,
      verbose = other.verbose,
      commandVerbose = other.commandVerbose,
      commentVerbose = other.commentVerbose,
      interactive = other.interactive,
      _parent = parent,
      _path = path;

  /// The folder the next command starts in.
  ///
  /// Changes whenever a command moves somewhere else (with `cd`, for
  /// example). Falls back to your app's folder if it gets deleted.
  String get path {
    if (!Directory(_path).existsSync()) _path = Directory.current.path;

    return _path;
  }

  /// Runs each line of [script] in turn and gives back their results.
  ///
  /// Throws a [ShellException] for the first line that fails, unless
  /// [throwOnError] is off. Stops early if [kill] is called.
  Future<List<ProcessResult>> run(String script) async {
    _killed = false;
    final results = <ProcessResult>[];
    for (final command in _commands(script)) {
      if (_killed) break;
      if (_isComment(command)) continue;

      final result = await _runCommand(command);
      if (_record(command, result, results)) break;
    }

    return results;
  }

  /// Runs each line of [script] in turn, waiting for each one to finish.
  ///
  /// Works like [run], except what commands print is shown after each one
  /// finishes rather than as it happens. Can't be used with [interactive].
  List<ProcessResult> runSync(String script) {
    if (interactive) {
      throw StateError(
        'runSync can\'t hand the terminal over; use run for interactive '
        'commands.',
      );
    }
    final results = <ProcessResult>[];
    for (final command in _commands(script)) {
      if (_isComment(command)) continue;

      final result = _runCommandSync(command);
      if (_record(command, result, results)) break;
    }

    return results;
  }

  /// Runs [executable] with [arguments] directly, without a shell.
  ///
  /// Nothing in [arguments] needs quoting, because no shell reads them. The
  /// program is looked up on your PATH with [CMD.findProgram]. Follows the
  /// same [verbose], [throwOnError] and [interactive] settings as [run].
  ///
  /// ```dart
  /// await Shell().runExecutableArguments('git', ['commit', '-m', "It's done"]);
  /// ```
  Future<ProcessResult> runExecutableArguments(
    String executable,
    List<String> arguments,
  ) async {
    final command = shellJoin([executable, ...arguments], shell: shell);
    _echo(command);

    final hasFolder = executable.contains('/') || executable.contains(r'\');
    final program = hasFolder
        ? FS.absolute(FS.join(path, executable))
        : await CMD.findProgram(executable) ?? executable;
    // Batch files can only be run by cmd.
    final isBatch =
        Platform.isWindows &&
        RegExp(r'\.(bat|cmd)$', caseSensitive: false).hasMatch(program);

    _killed = false;
    final process = await Process.start(
      program,
      arguments,
      workingDirectory: path,
      environment: environment,
      includeParentEnvironment: includeParentEnvironment,
      runInShell: isBatch,
      mode: interactive
          ? ProcessStartMode.inheritStdio
          : ProcessStartMode.normal,
    );
    final result = await _wait(process);
    if (throwOnError && result.failed) throw ShellException(command, result);

    return result;
  }

  /// A copy of this shell that starts in [directory].
  ///
  /// [directory] can be relative to [path], and `~` means your home folder.
  /// It must exist. This shell stays where it is.
  Shell cd(String directory) => Shell._copy(this, _resolve(directory), _parent);

  /// A copy of this shell that starts in [directory], which [popd] undoes.
  ///
  /// ```dart
  /// final docs = shell.pushd('doc');
  /// await docs.run('dart doc ..');
  /// final back = docs.popd(); // The same Shell as `shell`.
  /// ```
  Shell pushd(String directory) => Shell._copy(this, _resolve(directory), this);

  /// The shell [pushd] was called on to make this one.
  ///
  /// Throws a [StateError] if this shell didn't come from [pushd].
  Shell popd() {
    final parent = _parent;
    if (parent == null) {
      throw StateError('Nothing to popd back to; this Shell has no pushd.');
    }

    return parent;
  }

  /// Stops the command that is running, and the rest of the script.
  ///
  /// The stopped command fails, so [run] throws a [ShellException] if
  /// [throwOnError] is on. Programs the command started are stopped too.
  /// Gives back false if nothing was running.
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    final process = _running;
    if (process == null) return false;

    _killed = true;
    _killChildren(process.pid, signal);
    // On Windows the shell may already be gone along with its children.
    process.kill(signal);

    return true;
  }

  /// Adds [result] to [results], and whether the script should stop there.
  bool _record(
    String command,
    ProcessResult result,
    List<ProcessResult> results,
  ) {
    results.add(result);
    if (result.ok) return false;
    if (throwOnError) throw ShellException(command, result);

    return _killed;
  }

  /// Runs one [command] in [shell], showing its output as it arrives.
  Future<ProcessResult> _runCommand(String command) async {
    _echo(command);
    final prepared = _prepare(command);
    try {
      final process = await Process.start(
        prepared.program,
        prepared.arguments,
        workingDirectory: path,
        environment: environment,
        includeParentEnvironment: includeParentEnvironment,
        mode: interactive
            ? ProcessStartMode.inheritStdio
            : ProcessStartMode.normal,
      );

      return await _wait(process);
    } finally {
      _finish(prepared.temp, prepared.folderFile);
    }
  }

  /// Runs one [command] in [shell] and waits for it to finish.
  ProcessResult _runCommandSync(String command) {
    _echo(command);
    final prepared = _prepare(command);
    try {
      const text = Utf8Codec(allowMalformed: true);
      final result = Process.runSync(
        prepared.program,
        prepared.arguments,
        workingDirectory: path,
        environment: environment,
        includeParentEnvironment: includeParentEnvironment,
        stdoutEncoding: text,
        stderrEncoding: text,
      );
      if (verbose) {
        stdout.write(result.stdout);
        stderr.write(result.stderr);
      }

      return result;
    } finally {
      _finish(prepared.temp, prepared.folderFile);
    }
  }

  /// Makes the temp folder and the program and arguments for [command].
  ({Directory temp, String folderFile, String program, List<String> arguments})
  _prepare(String command) {
    // The shell writes the folder it ended in to this file, so the next
    // command can start there.
    final temp = Directory.systemTemp.createTempSync('cmdline_');
    final folderFile = '${temp.path}${Platform.pathSeparator}folder.txt';
    try {
      final (program, arguments) = _startArgs(
        shell,
        command,
        folderFile,
        temp.path,
        interactive,
      );

      return (
        temp: temp,
        folderFile: folderFile,
        program: program,
        arguments: arguments,
      );
    } catch (_) {
      _deleteTemp(temp);
      rethrow;
    }
  }

  /// Picks up the folder the shell ended in, then tidies up [temp].
  void _finish(Directory temp, String folderFile) {
    _rememberFolder(folderFile);
    _deleteTemp(temp);
  }

  /// Waits for [process] to end, collecting what it printed.
  Future<ProcessResult> _wait(Process process) async {
    _running = process;
    try {
      final output = StringBuffer();
      final errors = StringBuffer();
      if (!interactive) {
        // Nothing gets typed in, so close the input straight away.
        unawaited(process.stdin.close().catchError((_) {}));
        final outputDone = _collect(
          process.stdout,
          output,
          verbose ? stdout : null,
        );
        final errorsDone = _collect(
          process.stderr,
          errors,
          verbose ? stderr : null,
        );
        final streamsDone = Future.wait([outputDone, errorsDone]);
        final exitCode = await process.exitCode;
        if (_killed) {
          // Something the command started may still hold the output open,
          // so only wait a moment for the rest of it.
          await streamsDone
              .timeout(const Duration(milliseconds: 200))
              .catchError((_) => <void>[]);
        } else {
          await streamsDone;
        }

        return ProcessResult(process.pid, exitCode, '$output', '$errors');
      }

      return ProcessResult(process.pid, await process.exitCode, '', '');
    } finally {
      _running = null;
    }
  }

  /// Prints [command] as `$ command` if [commandVerbose] is on.
  void _echo(String command) {
    if (!commandVerbose) return;
    stdout.writeln('\$ ${command.replaceAll('\n', '\n  ')}');
  }

  /// Whether [command] is a `#` comment, printing it if [commentVerbose].
  bool _isComment(String command) {
    if (!command.startsWith('#')) return false;
    if (commentVerbose) stdout.writeln(command);

    return true;
  }

  /// Splits [script] into commands, keeping commands that span lines together.
  List<String> _commands(String script) {
    final commands = <String>[];
    final pending = <String>[];
    var depth = 0;
    for (final raw in LineSplitter.split(script)) {
      final line = raw.trim();
      if (pending.isEmpty && (line.isEmpty || line.startsWith('#'))) {
        if (line.isNotEmpty) commands.add(line);
        continue;
      }
      pending.add(line);
      depth += _openBrackets(line);
      if (depth > 0 || _continues(line)) continue;

      commands.add(pending.join('\n').trim());
      pending.clear();
      depth = 0;
    }
    if (pending.isNotEmpty) commands.add(pending.join('\n').trim());

    return commands;
  }

  /// Whether [line] carries on onto the next line.
  bool _continues(String line) {
    final continuation = switch (shell) {
      TerminalShell.powershell => '`',
      TerminalShell.cmd => '^',
      TerminalShell.bash || TerminalShell.sh => r'\',
    };
    if (line.endsWith(continuation)) return true;
    // cmd doesn't carry on after a pipe at the end of a line.
    if (shell == TerminalShell.cmd) return false;

    return line.endsWith('|') || line.endsWith('&&');
  }

  /// How many more brackets [line] opens than it closes, outside quotes.
  int _openBrackets(String line) {
    final opens = switch (shell) {
      TerminalShell.powershell => '{(',
      TerminalShell.cmd => '(',
      TerminalShell.bash || TerminalShell.sh => '{',
    };
    final closes = switch (shell) {
      TerminalShell.powershell => '})',
      TerminalShell.cmd => ')',
      TerminalShell.bash || TerminalShell.sh => '}',
    };
    var depth = 0;
    String? quote;
    for (final char in line.split('')) {
      if (quote != null) {
        if (char == quote) quote = null;
      } else if (char == "'" || char == '"') {
        quote = char;
      } else if (opens.contains(char)) {
        depth++;
      } else if (closes.contains(char)) {
        depth--;
      }
    }

    return depth;
  }

  /// [directory] as a full path from [path], which must exist.
  String _resolve(String directory) {
    var target = directory;
    if (target == '~' || target.startsWith('~/') || target.startsWith(r'~\')) {
      target = FS.homeDirectory + target.substring(1);
    }

    return _existingFolder(FS.absolute(FS.join(path, target)), 'directory');
  }

  /// Reads the folder the shell ended in, if it saved one.
  void _rememberFolder(String folderFile) {
    final file = File(folderFile);
    if (!file.existsSync()) return;

    var saved = file.readAsStringSync().trim();
    // Some shells start the file with an invisible byte order mark.
    if (saved.startsWith('﻿')) saved = saved.substring(1);
    if (saved.isNotEmpty && Directory(saved).existsSync()) _path = saved;
  }

  /// [folder] if it exists, otherwise an [ArgumentError] naming [name].
  static String _existingFolder(String folder, String name) {
    if (!Directory(folder).existsSync()) {
      throw ArgumentError.value(folder, name, 'The folder does not exist');
    }

    return folder;
  }

  /// Deletes [temp], or leaves it if it can't be deleted.
  static void _deleteTemp(Directory temp) {
    try {
      temp.deleteSync(recursive: true);
    } catch (_) {
      // Just a leftover temp file, so it's fine to leave it.
    }
  }

  /// Stops the programs process [pid] started, so their output closes too.
  static void _killChildren(int pid, ProcessSignal signal) {
    try {
      if (Platform.isWindows) {
        Process.runSync('taskkill', ['/PID', '$pid', '/T', '/F']);
      } else {
        Process.runSync('pkill', ['-${signal.signalNumber}', '-P', '$pid']);
      }
    } catch (_) {
      // Couldn't reach the children; killing the shell still stops the run.
    }
  }

  /// The PowerShell program to use, found the first time it is needed.
  static String? _powershell;

  /// The program and arguments that run [command] in [shell].
  static (String, List<String>) _startArgs(
    TerminalShell shell,
    String command,
    String folderFile,
    String tempFolder,
    bool interactive,
  ) {
    switch (shell) {
      case TerminalShell.powershell:
        final script = _powershellScript(command, folderFile);
        // An encoded command dodges every quoting problem, because Windows
        // can mangle quotes inside normal arguments.
        final encoded = base64.encode(_utf16le(script));

        return (
          _findPowershell(),
          [
            '-NoProfile',
            '-NoLogo',
            if (!interactive) '-NonInteractive',
            '-ExecutionPolicy',
            'Bypass',
            '-EncodedCommand',
            encoded,
          ],
        );

      case TerminalShell.cmd:
        // A batch file dodges cmd's quoting rules for "cmd /c".
        final batch = File('$tempFolder${Platform.pathSeparator}command.bat');
        batch.writeAsStringSync(_cmdScript(command, folderFile));

        return (
          Platform.environment['ComSpec'] ?? 'cmd.exe',
          ['/d', '/c', batch.path],
        );

      case TerminalShell.bash:
      case TerminalShell.sh:
        final program = shell == TerminalShell.bash ? 'bash' : '/bin/sh';

        return (program, ['-c', _shScript(command, folderFile)]);
    }
  }

  /// Wraps [command] so PowerShell prints UTF-8 and saves its folder.
  static String _powershellScript(String command, String folderFile) {
    // It ends with SetShouldExit instead of "exit", because "exit" throws
    // away table output PowerShell hasn't printed yet.
    return '''
\$ProgressPreference = 'SilentlyContinue'
\$__cmdlineEncoding = [Console]::OutputEncoding
try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new(\$false) } catch {}
\$__cmdlineOk = \$false
\$__cmdlineCode = \$null
try {
$command
\$__cmdlineOk = \$?
\$__cmdlineCode = \$LASTEXITCODE
} finally {
try { [Console]::OutputEncoding = \$__cmdlineEncoding } catch {}
try {
[IO.File]::WriteAllText(${_psQuote(folderFile)}, (Get-Location -PSProvider FileSystem).ProviderPath)
} catch {}
}
\$__cmdlineExit = if (\$__cmdlineOk) { 0 } elseif (\$__cmdlineCode) { \$__cmdlineCode } else { 1 }
\$Host.SetShouldExit(\$__cmdlineExit)
''';
  }

  /// Wraps [command] in a batch file that prints UTF-8 and saves its folder.
  static String _cmdScript(String command, String folderFile) {
    // Switch to UTF-8 (code page 65001) while the command runs, then put
    // back the old code page, since it is shared with your terminal.
    return [
      '@echo off',
      'for /f "tokens=2 delims=:." %%a in (\'chcp\') do set "__cmdline_cp=%%a"',
      'chcp 65001 >nul',
      command.replaceAll('\n', '\r\n'),
      'set "__cmdline_code=%errorlevel%"',
      'cd > "$folderFile"',
      'chcp %__cmdline_cp% >nul',
      'exit /b %__cmdline_code%',
      '',
    ].join('\r\n');
  }

  /// Wraps [command] so `sh` or `bash` saves its folder when it finishes.
  static String _shScript(String command, String folderFile) {
    // The trap runs even if the command calls "exit", and keeps its exit code.
    final save = _shQuote('pwd > ${_shQuote(folderFile)}');

    return 'trap $save EXIT\n$command';
  }

  /// Finds PowerShell 7 (`pwsh`), or Windows PowerShell if it isn't installed.
  static String _findPowershell() {
    if (_powershell != null) return _powershell!;

    // Only Windows has Windows PowerShell to fall back on.
    if (!Platform.isWindows) return _powershell = 'pwsh';

    var found = 'powershell';
    try {
      final result = Process.runSync('where', ['pwsh']);
      if (result.exitCode == 0) found = 'pwsh';
    } catch (_) {
      // No way to look it up, so stick with Windows PowerShell.
    }

    return _powershell = found;
  }

  /// Reads [stream] as UTF-8 text into [text], copying it to [echo] too.
  static Future<void> _collect(
    Stream<List<int>> stream,
    StringBuffer text,
    IOSink? echo,
  ) async {
    final decoded = stream.transform(const Utf8Decoder(allowMalformed: true));
    await for (final chunk in decoded) {
      text.write(chunk);
      echo?.write(chunk);
    }
  }

  /// [text] as UTF-16 little-endian bytes, which `-EncodedCommand` expects.
  static List<int> _utf16le(String text) {
    final bytes = <int>[];
    for (final unit in text.codeUnits) {
      bytes
        ..add(unit & 0xFF)
        ..add(unit >> 8);
    }

    return bytes;
  }

  /// Wraps [text] in single quotes for PowerShell.
  static String _psQuote(String text) => "'${text.replaceAll("'", "''")}'";

  /// Wraps [text] in single quotes for `sh` and `bash`.
  static String _shQuote(String text) => "'${text.replaceAll("'", r"'\''")}'";
}

/// The folder the top-level [run] is in, shared between calls.
String? _runFolder;

/// Runs each line of [script] in a [Shell], remembering the folder between calls.
///
/// A quick way to run a script without making a [Shell] first. A `cd` in one
/// call carries over to the next. The options work as they do on [Shell].
///
/// ```dart
/// await run('''
///   git fetch
///   git status --short
/// ''');
/// ```
///
/// {@category cmd}
Future<List<ProcessResult>> run(
  String script, {
  TerminalShell? shell,
  Map<String, String>? environment,
  bool throwOnError = true,
  bool verbose = true,
  bool? commandVerbose,
  bool interactive = false,
}) async {
  final folder = _runFolder;
  final runner = Shell(
    shell: shell,
    workingDirectory: folder != null && Directory(folder).existsSync()
        ? folder
        : null,
    environment: environment,
    throwOnError: throwOnError,
    verbose: verbose,
    commandVerbose: commandVerbose,
    interactive: interactive,
  );
  try {
    return await runner.run(script);
  } finally {
    _runFolder = runner.path;
  }
}

/// [argument] quoted for [shell] (default [Shell.defaultShell]), if it needs it.
///
/// Safe words like `build/app.exe` stay as they are. Anything else is put in
/// quotes so the shell reads it as one argument, exactly as written:
///
/// ```dart
/// shellArgument("it's here");                            // 'it''s here'
/// shellArgument(r'$HOME', shell: TerminalShell.bash);    // '$HOME'
/// ```
///
/// {@category cmd}
String shellArgument(String argument, {TerminalShell? shell}) {
  final kind = shell ?? Shell.defaultShell;
  final safe = switch (kind) {
    TerminalShell.powershell => RegExp(r'^[\w\-./\\:=+]+$'),
    TerminalShell.cmd => RegExp(r'^[\w\-./\\:+@]+$'),
    TerminalShell.bash || TerminalShell.sh => RegExp(r'^[\w\-./:=+,@%]+$'),
  };
  if (safe.hasMatch(argument)) return argument;

  return switch (kind) {
    TerminalShell.powershell => "'${argument.replaceAll("'", "''")}'",
    TerminalShell.cmd => '"${argument.replaceAll('"', '""')}"',
    TerminalShell.bash ||
    TerminalShell.sh => "'${argument.replaceAll("'", r"'\''")}'",
  };
}

/// [arguments] quoted for [shell] with [shellArgument], joined by spaces.
///
/// {@category cmd}
String shellArguments(Iterable<String> arguments, {TerminalShell? shell}) =>
    arguments
        .map((argument) => shellArgument(argument, shell: shell))
        .join(' ');

/// [arguments] made into one command line for [shell].
///
/// The opposite of [shellSplit]:
///
/// ```dart
/// shellJoin(['git', 'commit', '-m', 'Fix it']); // git commit -m 'Fix it'
/// ```
///
/// {@category cmd}
String shellJoin(List<String> arguments, {TerminalShell? shell}) =>
    shellArguments(arguments, shell: shell);

/// [command] split into arguments the way [shell] would read it.
///
/// Understands each shell's quotes and escapes, and gives back the words
/// without them. The opposite of [shellJoin]:
///
/// ```dart
/// shellSplit("git commit -m 'Fix it'"); // [git, commit, -m, Fix it]
/// ```
///
/// {@category cmd}
List<String> shellSplit(String command, {TerminalShell? shell}) {
  final kind = shell ?? Shell.defaultShell;
  final escape = switch (kind) {
    TerminalShell.powershell => '`',
    TerminalShell.cmd => '^',
    TerminalShell.bash || TerminalShell.sh => r'\',
  };
  final isPosix = kind == TerminalShell.bash || kind == TerminalShell.sh;

  final words = <String>[];
  final word = StringBuffer();
  var inWord = false;
  String? quote;
  final chars = command.split('');
  for (var i = 0; i < chars.length; i++) {
    final char = chars[i];
    final next = i + 1 < chars.length ? chars[i + 1] : null;

    if (quote == null) {
      if (char.trim().isEmpty) {
        if (inWord) words.add('$word');
        word.clear();
        inWord = false;
      } else if (char == escape && next != null) {
        word.write(next);
        inWord = true;
        i++;
      } else if (char == '"' || (char == "'" && kind != TerminalShell.cmd)) {
        quote = char;
        inWord = true;
      } else {
        word.write(char);
        inWord = true;
      }
    } else if (char == quote) {
      // PowerShell and cmd write a quote inside quotes by doubling it.
      if (!isPosix && next == quote) {
        word.write(char);
        i++;
      } else {
        quote = null;
      }
    } else if (quote == '"' && kind != TerminalShell.cmd && char == escape) {
      // Inside double quotes, sh only escapes a few characters.
      final escapes = !isPosix || (next != null && r'"\$`'.contains(next));
      if (escapes && next != null) {
        word.write(next);
        i++;
      } else {
        word.write(char);
      }
    } else {
      word.write(char);
    }
  }
  if (inWord) words.add('$word');

  return words;
}
