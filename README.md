<h1 align="center">cmdline</h1>

<p align="center">
  <strong>Build command-line apps people enjoy using, with one Dart package and zero dependencies.</strong>
</p>

<p align="center">
  <a href="https://sebastiantomlinsonnel.github.io/cmdline/docs/"><img src="https://img.shields.io/badge/Read_the_docs-%E2%86%92-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Read the docs" height="40"></a>
</p>

<p align="center">
  <a href="https://pub.dev/packages/cmdline"><img src="https://img.shields.io/pub/v/cmdline.svg" alt="pub package"></a>
  <a href="https://pub.dev/packages/cmdline/score"><img src="https://img.shields.io/pub/points/cmdline" alt="pub points"></a>
  <a href="https://pub.dev/packages/cmdline/score"><img src="https://img.shields.io/pub/likes/cmdline" alt="likes"></a>
  <a href="https://pub.dev/packages/cmdline"><img src="https://img.shields.io/badge/dependencies-0-brightgreen" alt="dependencies: 0"></a>
  <a href="https://github.com/sebastiantomlinsonnel/cmdline/blob/master/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="license: MIT"></a>
</p>

<p align="center">
  <a href="#build-a-cli-in-minutes">CLI builder</a> •
  <a href="#prompts-that-feel-native">Prompts</a> •
  <a href="#spinners-progress-bars-and-task-lists">Progress</a> •
  <a href="#logging">Logging</a> •
  <a href="#tables-boxes-and-trees">Tables</a> •
  <a href="#colours-and-styles">Styling</a> •
  <a href="#files-and-shell-commands">Shell</a> •
  <a href="#testing">Testing</a>
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/sebastiantomlinsonnel/cmdline/master/docs/demo-create-app.gif" alt="A project wizard built with cmdline: prompts with validation, a live task list and a summary box">
  <br>
  <em>That whole wizard is <a href="https://github.com/sebastiantomlinsonnel/cmdline/blob/master/example/create_app.dart">about 80 lines</a>.</em>
</p>

Commands and flags, interactive prompts, spinners, progress bars, task lists, tables, colours, logging, files and shell commands, all designed to work together. One import, and it
behaves the same in PowerShell, cmd and sh.

```sh
dart pub add cmdline
```

```dart
import 'package:cmdline/cmdline.dart';
```

## Why cmdline?

- **One import instead of five.** Parsing, prompts, progress, styling, logging and shell helpers come from one package, look like one product, and add no dependencies to your app.
- **Your CLI documents itself.** Every app gets `--help` for free. Add `--docs` and it writes a Markdown reference, or an interactive web page in the style of Swagger UI that
  builds command lines for your users.
- **Friendly mistakes.** Typos get a clear message and a hint, like `-p is not a flag. Options use capitals: -P`, and the right exit code, never a stack trace.
- **Safe in scripts and CI.** Piped input makes prompts ask one plain line at a time. In CI, or with `CMDLINE_PROMPTS=unattended`, they take their defaults. Colour turns itself off
  for `NO_COLOR` and piped output.
- **Testable.** `MockTerminal` plays key presses into your prompts and records the screen, so interactive code gets real unit tests.
- **Runs on the web too.** `package:cmdline/cmdline_web.dart` brings the styling, logging and helpers to web apps.

## Build a CLI in minutes

![A to-do app built with the CLI builder: help screen, commands, options, a prompt, a table and friendly errors](https://raw.githubusercontent.com/sebastiantomlinsonnel/cmdline/master/docs/demo-todo.gif)

Describe your commands and `cmdline` handles the rest:

```dart
import 'package:cmdline/cmdline.dart';

final cli = CLI(
  name: 'todo',
  help: 'A tiny to-do list for your terminal',
  version: '1.0.0',
  commands: [
    Command(
      name: 'add',
      help: 'Add a task',
      arguments: [Argument('text', help: 'What needs doing')],
      options: [
        Option(
          'priority',
          short: 'P',
          help: 'How important it is',
          allowed: ['low', 'normal', 'high'],
          defaultValue: 'normal',
        ),
      ],
      run: (input) {
        final text = input.argument('text');
        final priority = input.option('priority');
        print('Added "$text" ($priority)');
      },
    ),
  ],
);

void main(List<String> args) => cli.start(args);
```

```console
$ todo add "Ship v2" -P high
Added "Ship v2" (high)

$ todo add milk -p high
Error: -p is not a flag. Options use capitals: -P
Run "todo add --help" to see what is available.
```

Out of the box you get:

- A coloured `--help` screen for every command, plus `help <command>`.
- `--version`, and `--verbose` / `-v` wired to your `verbose(...)` log lines.
- `--new-window` / `-n`, which runs the same command again in a new terminal window (Windows Terminal, tmux, or your Linux terminal).
- Required arguments and options, allowed values, defaults, repeatable options, aliases and hidden commands.
- Errors with hints and exit code 64, and exit code 130 when the user presses Ctrl+C at a prompt.

Flags are on/off switches typed with two dashes (`--all`, `-a`). Options take a value and use one dash (`-priority high`, `-priority=high`, `-P high`). Short flags are lowercase
and short options are capitals, so the two never get mixed up.

The full version of this app is [`example/todo.dart`](example/todo.dart).

### Docs

Run your app with `--docs` and it writes a reference with an explanation and examples for every command, argument, flag and option. Pick the format when you create the CLI:

```dart
final cli = CLI(
  name: 'todo',
  docsFormat: DocsFormat.html, // or DocsFormat.markdown, the default
  commands: [...],
);
```

The HTML page is a single file with nothing to host. It has a search box, light and dark themes, copy buttons, and a **Try it out** panel that builds a valid command line as you
fill it in:

![The docs page --docs writes: a card per command and a Try it out panel building a command line](https://raw.githubusercontent.com/sebastiantomlinsonnel/cmdline/master/docs/docs-html.png)

Add your own examples next to the generated ones:

```dart
Command
(
name: 'add',
examples: [Example('"Ship v2" -P high', help: 'An important task')]
,
...
)
```

## Prompts that feel native

Text, passwords, numbers, menus, multi-select, fuzzy search, tags, grids, toggles and multi-line input, plus pickers for sliders, ranges, ratings, dates, files and colours. Every
prompt validates, supports defaults, and leaves a tidy one-line summary behind when it is answered.

```dart
final name = Prompts.ask('Project name', defaultValue: 'my_app');
final template = Prompts.select('Template', ['console', 'package', 'web']);
final features = Prompts.multiSelect('Features', ['Tests', 'CI', 'Docker']);
final port = Prompts.integer('Port', defaultValue: 8080, min: 1, max: 65535);
final secret = Prompts.password('API key');
final go = Prompts.confirm('Create it?', defaultValue: true);

final volume = Pickers.slider('Volume', start: 70, unit: '%');
final due = Pickers.date('Due date');
final file = Pickers.file('Open a file');
```

## Spinners, progress bars and task lists

![Progress bars that finish and one that fails](https://raw.githubusercontent.com/sebastiantomlinsonnel/cmdline/master/docs/demo-3-progress.gif)

```dart
// A spinner that ends with a tick, or a cross if the work throws.
final data = await
Spinner.run
('Downloading
'
, () => download(url));

// A progress bar.
final bar = ProgressBar('Copying files');
for (var i = 1; i <= 40; i++) {
await copy(i);
bar.value = i / 40;
}
bar.done('Copied 40 files');

// Several jobs side by side, each with its own live status line.
final reports = await Tasks.run([
Task('Download', (task) async => task.progress(3, 10)),
Task('Build', (task) async {
task.update('compiling');
await build();
})
,
]
);
```

## Logging

![Log levels and a spinner](https://raw.githubusercontent.com/sebastiantomlinsonnel/cmdline/master/docs/demo-1-logging.gif)

Levelled, coloured log lines that show the time since the last line, down to the microsecond, so slow steps stand out.

```dart
log
('Building for release
'
);debug('Using cache in .dart_tool/build');
warn('2 packages have newer versions', tag: 'pub');
fail('Could not reach the update server');
pass('Build finished');
verbose('Only shown with --verbose');

LogFile
(
'
build.log
'
); // every line is saved here too
```

## Tables, boxes and trees

![A table with coloured cells and a summary box](https://raw.githubusercontent.com/sebastiantomlinsonnel/cmdline/master/docs/demo-4-tables.gif)

Widgets line up even with colours, emoji and wide characters inside, and shrink to fit the terminal.

```dart
AnsiTheme.say
(
Widgets.table(
[
['args', '2.7.0', 'up to date'],
['http', '1.2.2', 'update'.foreground(AnsiPalette.butter)],
],
header: ['Package', 'Version', 'Status'],
));
AnsiTheme.say(Widgets.box('2 packages can be updated.', title: 'Summary'));
AnsiTheme.say(Widgets.callout('Deployed to production.', tone: Tone.success));
```

## Colours and styles

![Text styles, a colour palette and a blend](https://raw.githubusercontent.com/sebastiantomlinsonnel/cmdline/master/docs/demo-2-styling.gif)

Style any string with getters, from 16 colours up to true colour, plus clickable links. One theme sets the colours, symbols and box style for every prompt and widget.

```dart
import 'package:cmdline/ansi_constants.dart'; // for BoxChars
import 'package:cmdline/cmdline.dart';

print
('Done
'
.bold.foreground(AnsiPalette.mint));
print('Warning'.italic.background(const AnsiColourRgb.hex(0xFFB86C)));
print('pub.dev'.underline.link('https://pub.dev'));

AnsiTheme.current = AnsiTheme(
success: AnsiPalette.mint,
error: AnsiPalette.brick,
box: BoxChars.doubleLine,
);
```

## Files and shell commands

![A project shown as a tree, then searched](https://raw.githubusercontent.com/sebastiantomlinsonnel/cmdline/master/docs/demo-5-files.gif)

![A shell command that works and one that fails](https://raw.githubusercontent.com/sebastiantomlinsonnel/cmdline/master/docs/demo-6-shell.gif)

Write the scripts you'd write in Bash or PowerShell, in Dart, and have them run anywhere. Each line runs in turn, a failing one stops the script with a `ShellException`, and a `cd`
in one command even carries over to the next.

```dart
await run
('''
  git fetch
  git status --short

'''
);

final shell = Shell(verbose: false, throwOnError: false);
final [status] = await shell.pushd('packages/app').run('git status --short');
if (status.ok) print(status.lines);

await for (final file in FS.find('*.dart')) {
print(file);
}
FS.copyTree('assets', 'build/assets');
FS.showTree('lib');
FS.relative('lib/a.dart', from: 'test'); // ../lib/a.dart
FS.isWithin('lib', 'lib/src/cli.dart'); // true
FS.setExtension('lib/a.dart', '.js'); // lib/a.js
await Net.fetch('https://example.com/data.json'
,
'
data.json
'
);
```

## Testing

Script what the user presses and check what they get:

```dart
import 'package:cmdline/cmdline.dart';
import 'package:cmdline/testing.dart';
import 'package:test/test.dart';

void main() {
  test('picks Blue', () {
    final terminal = MockTerminal()
      ..press(Key.down)..press(Key.enter);

    final colour = terminal.run(() => Prompts.select('Colour', ['Red', 'Blue']));

    expect(colour, 'Blue');
  });
}
```

## Import only what you need

| Import                                | What you get                                                       |
|---------------------------------------|--------------------------------------------------------------------|
| `package:cmdline/cmdline.dart`        | Everything below, except `ansi_constants.dart` and `testing.dart`  |
| `package:cmdline/cli.dart`            | The CLI builder, prompts, pickers, widgets, spinners and tasks     |
| `package:cmdline/logging.dart`        | Log levels, log files and progress bars                            |
| `package:cmdline/ansi.dart`           | Styles, colours, themes and terminal escape codes                  |
| `package:cmdline/ansi_constants.dart` | Box styles (`BoxChars`) and raw ANSI constants                     |
| `package:cmdline/cmd.dart`            | Files, paths, shell commands, processes and downloads              |
| `package:cmdline/core.dart`           | Extensions and helpers for strings, numbers, lists, dates and more |
| `package:cmdline/cmdline_web.dart`    | The parts that also run on the web                                 |
| `package:cmdline/testing.dart`        | `MockTerminal` for testing prompts                                 |

## Try it

Clone the repository and run the examples:

```sh
dart run example/create_app.dart       # the project wizard above
dart run example/todo.dart --help      # the to-do app
dart run example/todo.dart --docs      # writes todo.html
dart run example/main.dart --all       # a tour of every feature
```

## Documentation

Every class and function is documented with examples. Browse the **[full documentation](https://sebastiantomlinsonnel.github.io/cmdline/docs/)**, or
the [API reference on pub.dev](https://pub.dev/documentation/cmdline/latest/).
