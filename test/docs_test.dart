import 'dart:io';

import 'package:cmdline/cmdline.dart';
import 'package:test/test.dart';

/// A small todo program that uses every kind of flag, option and argument.
CLI todo() => CLI(
  name: 'todo',
  help: 'A tiny todo app',
  version: '1.0.0',
  flags: [const Flag('quiet', short: 'q', help: 'Print less')],
  options: [const Option('store', short: 'S', help: 'Where tasks are kept')],
  commands: [
    Command(
      name: 'add',
      aliases: ['new'],
      help: 'Add a task',
      arguments: [
        const Argument('text', help: 'What to do'),
        const Argument('note', help: 'An extra note', required: false),
      ],
      flags: [
        const Flag('urgent', short: 'u', help: 'Put it at the top'),
        const Flag(
          'sync',
          help: 'Sync after adding',
          defaultValue: true,
          negatable: true,
        ),
        const Flag('secret', help: 'Hidden flag', hidden: true),
      ],
      options: [
        const Option(
          'priority',
          short: 'P',
          help: 'How important it is',
          allowed: ['low', 'mid', 'high'],
          defaultValue: 'low',
        ),
        const Option(
          'tag',
          help: 'A label',
          valueName: 'label',
          multiple: true,
        ),
        const Option('owner', help: 'Who does it', required: true),
      ],
      examples: [const Example('"Buy milk" -u', help: 'An urgent task')],
      run: (_) {},
    ),
    Command(
      name: 'list',
      help: 'Show tasks',
      commands: [Command(name: 'done', help: 'Finished tasks', run: (_) {})],
    ),
    Command(name: 'debug', help: 'Hidden command', hidden: true, run: (_) {}),
  ],
);

void main() {
  group('DocsWriter.build', () {
    final docs = DocsWriter([todo()]).build();

    test('has a linked section for every visible command', () {
      for (final path in ['todo', 'todo add', 'todo list', 'todo list done']) {
        final anchor = path.replaceAll(' ', '-');
        expect(docs, contains('\n## $path\n'));
        expect(docs, contains('[$path](#$anchor)'));
      }
    });

    test('leaves out hidden commands and flags', () {
      expect(docs, isNot(contains('todo debug')));
      expect(docs, isNot(contains('--secret')));
    });

    test('has no ANSI escape codes', () {
      expect(docs, isNot(contains('\x1B')));
    });

    test('explains and shows examples for flags', () {
      expect(docs, contains('#### `--urgent`, `-u`'));
      expect(docs, contains('Put it at the top'));
      expect(docs, contains('todo add <text> -owner <owner> -u\n'));
      expect(docs, contains('#### `--[no-]sync`'));
      expect(docs, contains('- On by default.'));
      expect(docs, contains('todo add <text> -owner <owner> --no-sync\n'));
    });

    test('explains and shows examples for options', () {
      expect(docs, contains('#### `-priority <priority>`, `-P`'));
      expect(docs, contains('Allowed values: `low`, `mid`, `high`.'));
      expect(docs, contains('Default: `low`.'));
      // The sample value skips the default, so the example changes something.
      expect(docs, contains('todo add <text> -owner <owner> -P mid\n'));
      expect(docs, contains('todo add <text> -owner <owner> -tag=<label>\n'));
      expect(docs, contains('-tag <label> -tag <label>'));
      expect(docs, contains('Required: the command stops with an error'));
      // A required option's own examples don't type it twice.
      expect(docs, contains('todo add <text> -owner=<owner>\n'));
    });

    test('explains and shows examples for arguments', () {
      expect(docs, contains('#### `<text>`'));
      expect(
        docs,
        contains('- Required: the 1st plain word after `todo add`.'),
      );
      expect(docs, contains('#### `[note]`'));
      expect(
        docs,
        contains('- Optional: the 2nd plain word after `todo add`.'),
      );
      expect(docs, contains('todo add <text> <note> -owner <owner>\n'));
    });

    test('lists flags and options inherited from commands above', () {
      expect(
        docs,
        contains('- `--quiet`, `-q` from [todo](#todo): Print less'),
      );
      expect(docs, contains('- `-store <store>`, `-S` from [todo](#todo)'));
    });

    test('writes hand-written examples with the command path', () {
      expect(docs, contains('# An urgent task\ntodo add "Buy milk" -u'));
    });

    test('documents the built-in flags', () {
      expect(docs, contains('`--version`'));
      expect(
        docs,
        contains(
          '- `--docs`: Writes docs like these for every command to `todo.md` '
          'in the current folder. Type it as `todo --docs`.',
        ),
      );
    });
  });

  test('a branch only documents itself and what is inside it', () {
    final cli = todo();
    final list = cli.findCommand('list')!;
    final writer = DocsWriter([cli, list]);
    final docs = writer.build();

    expect(writer.fileName, 'todo-list.md');
    expect(docs, startsWith('# Command reference: todo list\n'));
    expect(docs, contains('\n## todo list done\n'));
    expect(docs, isNot(contains('\n## todo add\n')));
    // The root's section isn't in this file, so it isn't linked.
    expect(docs, contains('- `--quiet`, `-q` from `todo`: Print less'));
  });

  test('write saves the docs as <path>.md', () {
    final folder = Directory.systemTemp.createTempSync('cmdline_docs_');
    addTearDown(() => folder.deleteSync(recursive: true));

    final writer = DocsWriter([todo()]);
    final file = writer.write(folder);

    expect(file.path, endsWith('todo.md'));
    expect(file.readAsStringSync(), writer.build());
  });

  group('Parser --docs', () {
    test('asks for the docs without checking required parts', () {
      final result = Parser(todo(), ['add', '--docs']).parse();

      expect(result.docsWanted, isTrue);
      expect(result.command.name, 'add');
    });

    test('a declared docs flag wins over the built-in one', () {
      final cli = CLI(name: 'app', flags: [const Flag('docs')], run: (_) {});
      final result = Parser(cli, ['--docs']).parse();

      expect(result.docsWanted, isFalse);
      expect(result.input.flag('docs'), isTrue);
    });
  });

  group('global flags', () {
    test('the help screen keeps them apart from the command\'s flags', () {
      final cli = todo();
      final help = HelpPrinter([cli, cli.findCommand('add')!]).build().plain;
      final flags = help.substring(
        help.indexOf('Flags'),
        help.indexOf('Options'),
      );
      final global = help.substring(help.indexOf('Global Flags'));

      expect(flags, contains('--urgent'));
      expect(flags, isNot(contains('--help')));
      expect(flags, isNot(contains('--verbose')));
      expect(global, contains('-h, --help'));
      expect(global, contains('-v, --verbose'));
      expect(global, isNot(contains('--urgent')));
      // Like --version, --docs is only listed on the program itself.
      expect(global, isNot(contains('--docs')));
      expect(global, isNot(contains('--version')));
      final root = HelpPrinter([cli]).build().plain;
      expect(root.substring(root.indexOf('Global Flags')), contains('--docs'));
    });

    test('each command section in the docs lists them', () {
      final docs = DocsWriter([todo()]).build();
      final root = docs.substring(
        docs.indexOf('\n## todo\n'),
        docs.indexOf('\n## todo add\n'),
      );
      final add = docs.substring(
        docs.indexOf('\n## todo add\n'),
        docs.indexOf('\n## todo list\n'),
      );

      expect(add, contains('### Global flags'));
      expect(
        add,
        contains('- `--help`, `-h`: Shows the help screen of `todo add`.'),
      );
      expect(add, contains('- `--verbose`, `-v`: Show extra detail.'));
      // --version and --docs are only listed on the program itself.
      expect(add, isNot(contains('`--version`')));
      expect(add, isNot(contains('`--docs`')));
      expect(root, contains('- `--version`: Shows the version of `todo`.'));
      expect(
        root,
        contains(
          '- `--docs`: Writes the docs of `todo` and every command inside '
          'it to `todo.md` in the current folder.',
        ),
      );
    });

    test('a command\'s own flags take over their names', () {
      final cli = CLI(
        name: 'app',
        flags: [
          const Flag('vivid', short: 'v'),
          const Flag('docs'),
        ],
        run: (_) {},
      );
      final docs = DocsWriter([cli]).build();
      final global = docs.substring(docs.lastIndexOf('### Global flags'));

      expect(global, contains('- `--verbose`: Show extra detail.'));
      expect(global, isNot(contains('`--docs`')));
    });
  });

  group('HTML docs', () {
    final cli = CLI(
      name: 'todo',
      help: 'Tasks & <script>alert(1)</script>',
      version: '1.0.0',
      docsFormat: DocsFormat.html,
      commands: todo().commands,
    );
    final writer = DocsWriter([cli], format: cli.docsFormat);
    final html = writer.build();

    test('is one self-contained page named after the command', () {
      expect(writer.fileName, 'todo.html');
      expect(html, startsWith('<!doctype html>'));
      expect(html, isNot(contains('src="http')));
      expect(html, isNot(contains('href="http')));
    });

    test('escapes the developer\'s text', () {
      expect(
        html,
        contains('Tasks &amp; &lt;script&gt;alert(1)&lt;/script&gt;'),
      );
      expect(html, isNot(contains('<script>alert(1)')));
    });

    test('has a card for every visible command only', () {
      for (final id in ['todo', 'todo-add', 'todo-list', 'todo-list-done']) {
        expect(html, contains('<details class="op '));
        expect(html, contains('id="$id"'));
      }
      expect(html, isNot(contains('id="todo-debug"')));
      expect(html, isNot(contains('secret')));
      expect(html, contains('<span class="badge">GROUP</span>'));
    });

    test('documents parameters with their rules and examples', () {
      expect(
        html,
        contains('<code>-priority &lt;priority&gt;</code>, <code>-P</code>'),
      );
      expect(html, contains('Allowed values: <code>low</code>'));
      expect(
        html,
        contains('todo add &lt;text&gt; -owner &lt;owner&gt; -P mid'),
      );
      expect(
        html,
        contains('<tr class="group"><th colspan="2">Global flags</th></tr>'),
      );
      expect(html, contains('todo add &quot;Buy milk&quot; -u'));
    });

    test('builds Try it out fields from the parameters', () {
      expect(
        html,
        contains('data-kind="argument" data-name="text" data-required="true"'),
      );
      expect(
        html,
        contains('data-kind="flag" data-name="urgent" data-short="u"'),
      );
      expect(html, contains('<option value="on">--sync</option>'));
      expect(html, contains('<option value="off">--no-sync</option>'));
      expect(
        html,
        contains('<option value="low" selected>low (default)</option>'),
      );
      expect(
        html,
        contains('data-name="owner" data-value="owner" data-required="true"'),
      );
      expect(html, contains('data-multiple="true"'));
      expect(html, contains('<legend>Global flags</legend>'));
    });

    test('the help screen says --docs writes HTML', () {
      expect(
        HelpPrinter([cli]).build().plain,
        contains('interactive HTML docs'),
      );
    });
  });

  test('the help screen lists --docs', () {
    expect(HelpPrinter([todo()]).build().plain, contains('--docs'));
  });
}
