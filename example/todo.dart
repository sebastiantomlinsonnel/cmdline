/// A small but complete to-do app, built with the CLI builder.
///
/// Shows commands, aliases, arguments, flags, options, hand-written examples,
/// a prompt when something is left out, tables and the `--docs` page.
///
///   dart run example/todo.dart --help
///   dart run example/todo.dart add "Buy milk"
///   dart run example/todo.dart add "Ship v2" -P high -T work
///   dart run example/todo.dart list
///   dart run example/todo.dart done 1
///   dart run example/todo.dart --docs      (writes todo.html)
///
/// Tasks are kept in a JSON file in the system temp folder.
library;

import 'dart:convert';
import 'dart:io';

import 'package:cmdline/cmdline.dart';

/// The whole program: four commands and everything they understand.
final cli = CLI(
  name: 'todo',
  help: 'A tiny to-do list for your terminal',
  version: '1.0.0',
  docsFormat: DocsFormat.html,
  commands: [
    Command(
      name: 'add',
      aliases: ['new'],
      help: 'Add a task',
      arguments: [
        const Argument(
          'text',
          help: 'What needs doing. Leave it out to be asked',
          required: false,
        ),
      ],
      options: [
        const Option(
          'priority',
          short: 'P',
          help: 'How important it is',
          allowed: ['low', 'normal', 'high'],
          defaultValue: 'normal',
        ),
        const Option(
          'tag',
          short: 'T',
          help: 'A label for the task. Give it more than once for more',
          valueName: 'label',
          multiple: true,
        ),
      ],
      examples: [
        const Example('"Buy milk"', help: 'Add a task'),
        const Example(
          '"Ship v2" -P high -T work -T release',
          help: 'An important task with two tags',
        ),
      ],
      run: _add,
    ),
    Command(
      name: 'list',
      aliases: ['ls'],
      help: 'Show your tasks',
      flags: [const Flag('all', short: 'a', help: 'Show finished tasks too')],
      run: _list,
    ),
    Command(
      name: 'done',
      help: 'Mark a task as finished',
      arguments: [const Argument('id', help: 'The number "todo list" shows')],
      examples: [const Example('1', help: 'Finish task #1')],
      run: _done,
    ),
    Command(
      name: 'clear',
      help: 'Remove every finished task',
      flags: [const Flag('yes', short: 'y', help: "Don't ask first")],
      run: _clear,
    ),
  ],
);

Future<void> main(List<String> args) => cli.start(args);

/// Adds a task, asking for its text when it wasn't typed.
void _add(Input input) {
  final text = input.argument('text') ?? Prompts.ask('What needs doing?');
  final tasks = _load();
  final id = tasks.fold(0, (top, task) => task.id > top ? task.id : top) + 1;

  _save([
    ...tasks,
    Todo(id, text, input.option('priority')!, input.options('tag')),
  ]);
  _ok('Added #$id ${text.bold}');
}

/// Shows the tasks as a table.
void _list(Input input) {
  final tasks = [
    for (final task in _load())
      if (input.flag('all') || !task.done) task,
  ];
  if (tasks.isEmpty) {
    AnsiTheme.say('Nothing to do. Add a task with ${'todo add'.bold}.');

    return;
  }

  final colours = {
    'high': AnsiPalette.rose,
    'normal': AnsiPalette.butter,
    'low': AnsiPalette.mint,
  };
  AnsiTheme.say(
    Widgets.table(
      [
        for (final task in tasks)
          [
            '#${task.id}',
            task.done ? task.text.strikethrough.dim : task.text,
            task.priority.foreground(colours[task.priority]!),
            task.tags.join(', ').dim,
          ],
      ],
      header: ['ID', 'Task', 'Priority', 'Tags'],
      rightAligned: {0},
    ),
  );
}

/// Marks a task as finished.
void _done(Input input) {
  final typed = input.argument('id')!;
  final tasks = _load();
  final task = tasks.where((t) => '${t.id}' == typed).firstOrNull;
  if (task == null) {
    _problem('There is no task #$typed. Run ${'todo list'.bold} to see them.');
    exitCode = 1;

    return;
  }

  task.done = true;
  _save(tasks);
  _ok('Finished ${task.text.bold}');
}

/// Removes finished tasks, after asking unless `--yes` was typed.
void _clear(Input input) {
  final tasks = _load();
  final finished = tasks.where((t) => t.done).length;
  if (finished == 0) {
    AnsiTheme.say('There are no finished tasks to remove.');

    return;
  }

  final sure =
      input.flag('yes') ||
      Prompts.confirm('Remove $finished finished task(s)?', defaultValue: true);
  if (!sure) return;

  _save([
    for (final task in tasks)
      if (!task.done) task,
  ]);
  _ok('Removed $finished finished task(s)');
}

/// One thing to do.
class Todo {
  /// The number shown in the list.
  final int id;

  /// What needs doing.
  final String text;

  /// `low`, `normal` or `high`.
  final String priority;

  /// Labels for the task.
  final List<String> tags;

  /// Whether it is finished.
  bool done;

  /// Creates a task that isn't finished yet.
  Todo(this.id, this.text, this.priority, this.tags, {this.done = false});

  /// Reads a task saved by [toJson].
  Todo.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      text = json['text'] as String,
      priority = json['priority'] as String,
      tags = [...json['tags'] as List].cast<String>(),
      done = json['done'] as bool;

  /// The task as JSON.
  Map<String, Object> toJson() => {
    'id': id,
    'text': text,
    'priority': priority,
    'tags': tags,
    'done': done,
  };
}

/// Where the tasks are kept.
final File _file = File(
  '${Directory.systemTemp.path}${Platform.pathSeparator}cmdline_todo.json',
);

/// Reads the saved tasks.
List<Todo> _load() => _file.existsSync()
    ? [
        for (final json in jsonDecode(_file.readAsStringSync()) as List)
          Todo.fromJson(json as Map<String, dynamic>),
      ]
    : [];

/// Saves [tasks], replacing what was there.
void _save(List<Todo> tasks) => _file.writeAsStringSync(jsonEncode(tasks));

/// Prints [message] after a tick, in the theme's success colour.
void _ok(String message) =>
    AnsiTheme.say(AnsiTheme.current.successLine(message));

/// Prints [message] after a cross, in the theme's error colour.
void _problem(String message) =>
    AnsiTheme.say(AnsiTheme.current.errorLine(message));
