# Examples

Four runnable examples live in this folder:

| File                                 | What it shows                                                                                                                |
|--------------------------------------|------------------------------------------------------------------------------------------------------------------------------|
| [`create_app.dart`](create_app.dart) | A "create a new project" wizard: prompts with validation, a live task list and a summary box                                 |
| [`todo.dart`](todo.dart)             | A complete to-do app built with the CLI builder: commands, arguments, flags, options, `--help`, friendly errors and `--docs` |
| [`file_structure.dart`](file_structure.dart) | Describes a set of folders, shows what is missing, then creates it |
| [`main.dart`](main.dart)             | A tour of every feature, one command per area: `dart run example/main.dart --help`                                           |

## A project wizard in about 80 lines

![The create_app wizard](https://raw.githubusercontent.com/sebastiantomlinsonnel/cmdline/master/doc/demo-create-app.gif)

```dart
/// A "create a new project" wizard, like the ones npm and Flutter have.
///
/// Asks a few questions, builds the project with a live task list, then
/// shows the next steps in a box. It only pretends to build: nothing is
/// written to disk.
///
///   dart run example/create_app.dart
library;

import 'package:cmdline/cmdline.dart';

Future<void> main() async {
  AnsiTheme.say(
    Widgets.box(
      'Answer a few questions and your project is ready to go.',
      title: 'create_app',
      colour: AnsiPalette.sky,
    ),
  );

  final name = Prompts.ask(
    'Project name',
    defaultValue: 'weather_cli',
    validator: (answer) =>
    RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(answer)
        ? null
        : 'Use lowercase letters, digits and underscores',
  );
  final template = Prompts.select(
    'Template',
    ['console', 'package', 'server', 'web'],
    note: (template) =>
    switch (template) {
      'console' => 'a command-line app',
      'package' => 'a library to share on pub.dev',
      'server' => 'an HTTP server',
      _ => 'a web app',
    },
  );
  final features = Prompts.multiSelect(
    'Features',
    ['Tests', 'Linting', 'GitHub Actions', 'Docker'],
    selected: ['Tests', 'Linting'],
  );
  final git = Prompts.confirm('Create a git repository?', defaultValue: true);

  AnsiTheme.say('');
  final clock = Stopwatch()
    ..start();
  await Tasks.run([
    Task('Writing files', (task) async {
      for (var file = 1; file <= 12; file++) {
        await _work(70);
        task.progress(file, 12);
      }
    }),
    Task('Getting packages', (task) async {
      for (final package in ['args', 'http', 'lints', 'test']) {
        task.update(package);
        await _work(280);
      }
      task.update('');
    }),
    for (final feature in features)
      Task('Adding $feature', (_) => _work(500 + feature.length * 40)),
    if (git) Task('Creating a git repository', (_) => _work(600)),
  ]);

  final seconds = (clock.elapsed.inMilliseconds / 1000).toStringAsFixed(1);
  AnsiTheme.say(AnsiTheme.current.successLine('Created $name in ${seconds}s'));
  AnsiTheme.say(
    Widgets.box(
      [
        '${name.bold} is a new ${template.bold} project.',
        '',
        'Next steps:',
        '  ${'cd $name'.foreground(AnsiPalette.sky)}',
        '  ${'dart run'.foreground(AnsiPalette.sky)}',
      ].join('\n'),
      title: 'Done',
      colour: AnsiPalette.mint,
    ),
  );
}

/// Stands in for real work that takes [milliseconds].
Future<void> _work(int milliseconds) =>
    Future<void>.delayed(Duration(milliseconds: milliseconds));
```

## A to-do app with the CLI builder

![The todo app](https://raw.githubusercontent.com/sebastiantomlinsonnel/cmdline/master/doc/demo-todo.gif)

```sh
dart run example/todo.dart --help
dart run example/todo.dart add "Ship v2" -P high -T work
dart run example/todo.dart list
dart run example/todo.dart --docs      # writes todo.html
```

See [`todo.dart`](todo.dart) for the code.
