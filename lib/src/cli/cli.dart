import 'dart:io';

import 'package:cmdline/cmdline.dart';

/// The whole program: the top command plus a version and a [start] method.
///
/// A [CLI] is a [Command], so it takes the same `flags`, `options`,
/// `commands` and `run`. Flags and options given here work in every
/// sub-command as well.
///
/// ```dart
/// final cli = CLI(
///   name: 'todo',
///   about: 'A tiny todo app',
///   version: '1.0.0',
///   commands: [Command(name: 'list', run: (input) => print('Nothing yet'))],
/// );
///
/// void main(List<String> arguments) => cli.start(arguments);
/// ```
///
/// {@category cli}
class CLI extends Command {
  /// The version shown by `--version` and at the top of the help screen.
  ///
  /// When left out, `--version` isn't available.
  final String? version;

  /// The kind of file `--docs` writes: Markdown (the default) or HTML.
  ///
  /// [DocsFormat.markdown] writes `todo.md`, ready for a repository or wiki.
  /// [DocsFormat.html] writes `todo.html`, an interactive page in the style
  /// of Swagger UI, with a "Try it out" panel that builds command lines.
  ///
  /// ```dart
  /// CLI(name: 'todo', docsFormat: DocsFormat.html, commands: [...])
  /// ```
  final DocsFormat docsFormat;

  /// The path to write the docs to
  final String? docsPath;

  /// The `--verbose` / `-v` flag every [CLI] gets for free.
  ///
  /// Read it with `input.verbose`. When the user types it,
  /// `Logger.instance.debugMode` is turned on, so `verbose` log messages are
  /// shown. Declare your own `verbose` flag to replace it.
  static const Flag verboseFlag = Flag(
    'verbose',
    short: 'v',
    help: 'Show extra detail',
  );

  /// The `--new-window` / `-n` flag every [CLI] gets for free.
  ///
  /// When the user types it, the program runs again in a new terminal
  /// window, with the same words except this flag (see [CMD.runInNewWindow]).
  /// Your commands never see it. Declare your own `new-window` flag, or your own
  /// `-n` flag, to replace it.
  static const Flag newWindowFlag = Flag(
    'new-window',
    short: 'n',
    help: 'Run the command in a new terminal window',
  );

  /// Creates the program.
  CLI({
    required super.name,
    super.help,
    this.version,
    this.docsFormat = DocsFormat.markdown,
    this.docsPath,
    super.flags,
    super.options,
    super.arguments,
    super.commands,
    super.examples,
    super.run,
  });

  /// Reads what the user typed and runs the matching command.
  ///
  /// Also handles `--help`, `--version` and mistakes for you:
  /// * `--help` or `-h` prints the help screen of the picked command.
  /// * `--new-window` or `-n` runs the same command again in a new terminal
  ///   window, before anything else happens (see [newWindowFlag]).
  /// * `--version` prints [name] and [version].
  /// * `--docs` writes docs for the picked command and everything inside it
  ///   to the current folder, in [docsFormat] (see [DocsWriter]).
  /// * A mistake prints a red error and sets the exit code to 64.
  /// * A command without a `run` function prints its help screen.
  /// * A cancelled prompt ([PromptCancelled]) sets the exit code to 130.
  Future<void> start(List<String> args) async {
    final ParseResult result;
    try {
      result = Parser(this, args).parse();
    } on CLIError catch (error) {
      stderr.writeln(HelpPrinter.error(error));
      exitCode = 64;

      return;
    }

    if (result.newWindowWanted) {
      if (!await CMD.runInNewWindow(result.relaunchArguments)) {
        stderr.writeln(
          AnsiTheme.current.errorLine(
            'Could not open a new terminal. Set the TERMINAL variable to the '
            'one you use.',
          ),
        );
        exitCode = 69; // EX_UNAVAILABLE: no terminal to open.
      }

      return;
    }

    if (result.versionWanted) {
      stdout.writeln(version);

      return;
    }

    if (result.docsWanted) {
      final theme = AnsiTheme.current;
      try {
        final file = DocsWriter(
          result.commands,
          format: docsFormat,
        ).write(Directory(docsPath ?? Directory.current.path));
        stdout.writeln(theme.successLine('Wrote ${file.path}'));
        await CMD.openWithDefaultApp(file.path);
        stdout.writeln(theme.successLine('Opened ${file.path}'));
      } on FileSystemException catch (error) {
        stderr.writeln(
          theme.errorLine('Could not write the docs: ${error.message}'),
        );
        exitCode = 73; // EX_CANTCREAT: the output file can't be created.
      }

      return;
    }

    final run = result.command.run;
    if (result.helpWanted || run == null) {
      stdout.writeln(HelpPrinter(result.commands).build());

      return;
    }

    // --verbose shows verbose() messages. It only ever turns debug mode on,
    // so a Logger.start(debugMode: true) in your code still counts.
    if (result.input.verbose) Logger.instance.debugMode = true;

    try {
      await run(result.input);
    } on PromptCancelled {
      // The prompt already left a "cancelled" line; 130 is the Ctrl+C code.
      exitCode = 130;
    }
  }
}
