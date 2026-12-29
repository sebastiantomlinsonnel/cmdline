import 'docs_model.dart';

/// Writes a [DocsPage] as Markdown.
class MarkdownDocs {
  /// What to write.
  final DocsPage page;

  /// Prepares to write [page].
  const MarkdownDocs(this.page);

  /// The whole Markdown document as one string.
  String render() {
    final out = StringBuffer();

    out.writeln('# Command reference: ${page.path}');
    out.writeln();
    if (page.help.isNotEmpty) {
      out.writeln(_text(page.help));
      out.writeln();
    }
    if (page.version != null) {
      out.writeln('Version `${page.version}`.');
      out.writeln();
    }

    _writeContents(out);
    _writeConventions(out);
    for (final command in page.commands) {
      _writeCommand(out, command);
    }

    return '${out.toString().trimRight()}\n';
  }

  /// Writes the linked list of every documented command.
  void _writeContents(StringBuffer out) {
    out.writeln('## Contents');
    out.writeln();
    out.writeln('- [How to type things](#how-to-type-things)');
    for (final command in page.commands) {
      final indent = '  ' * command.depth;
      final link = '[${command.path}](#${command.anchor})';
      out.writeln(
        command.help.isEmpty
            ? '$indent- $link'
            : '$indent- $link: ${_text(command.help)}',
      );
    }
    out.writeln();
  }

  /// Writes how flags, options and arguments are typed, and the built-ins.
  void _writeConventions(StringBuffer out) {
    out.writeln('## How to type things');
    out.writeln();
    out.writeln('| You type | What it means |');
    out.writeln('| --- | --- |');
    for (final (typed, meaning) in page.conventions) {
      out.writeln('| $typed | $meaning |');
    }
    out.writeln();
    out.writeln(page.conventionsNote);
    out.writeln();

    out.writeln('### Global flags');
    out.writeln();
    out.writeln('These work with every command:');
    out.writeln();
    for (final (label, text) in page.builtIns) {
      out.writeln('- $label: $text');
    }
    out.writeln();
  }

  /// Writes the section for [command].
  void _writeCommand(StringBuffer out, CommandDoc command) {
    out.writeln('## ${command.path}');
    out.writeln();
    if (command.help.isNotEmpty) {
      out.writeln(_text(command.help));
      out.writeln();
    }
    if (command.aliases.isNotEmpty) {
      final aliases = [
        for (final a in command.aliases) '`${command.parentPath} $a`',
      ];
      out.writeln('Can also be typed as ${aliases.join(', ')}.');
      out.writeln();
    }
    if (command.isGroup) {
      out.writeln(
        'On its own it shows its help screen; pick one of its commands to do '
        'something.',
      );
      out.writeln();
    }

    out.writeln('### Usage');
    out.writeln();
    _writeShell(out, [command.usage]);

    _writeSubCommands(out, command);
    _writeArguments(out, command);
    _writeFlags(out, command);
    _writeOptions(out, command);
    _writeInherited(out, command);
    _writeGlobalFlags(out, command);
    _writeExamples(out, command);
  }

  /// Writes the table of commands inside [command].
  void _writeSubCommands(StringBuffer out, CommandDoc command) {
    if (command.children.isEmpty) return;

    out.writeln('### Commands');
    out.writeln();
    out.writeln('| Command | Also typed as | What it does |');
    out.writeln('| --- | --- | --- |');
    for (final sub in command.children) {
      final aliases = [for (final a in sub.aliases) '`$a`'].join(', ');
      out.writeln(
        '| [${sub.path}](#${sub.anchor}) | $aliases | ${_cell(sub.help)} |',
      );
    }
    out.writeln();
  }

  /// Writes one entry per argument, with an example of typing it.
  void _writeArguments(StringBuffer out, CommandDoc command) {
    if (command.arguments.isEmpty) return;

    out.writeln('### Arguments');
    out.writeln();
    for (final argument in command.arguments) {
      out.writeln('#### `${argument.label}`');
      out.writeln();
      _writeHelpAndNotes(out, argument.help, argument.notes);
      _writeShell(out, argument.examples);
    }
  }

  /// Writes one entry per flag, with examples of typing it.
  void _writeFlags(StringBuffer out, CommandDoc command) {
    if (command.flags.isEmpty) return;

    out.writeln('### Flags');
    out.writeln();
    for (final flag in command.flags) {
      out.writeln('#### ${_flagLabel(flag)}');
      out.writeln();
      _writeHelpAndNotes(out, flag.help, flag.notes);
      _writeShell(out, flag.examples);
    }
  }

  /// Writes one entry per option, with examples of typing it.
  void _writeOptions(StringBuffer out, CommandDoc command) {
    if (command.options.isEmpty) return;

    out.writeln('### Options');
    out.writeln();
    for (final option in command.options) {
      out.writeln('#### ${_optionLabel(option)}');
      out.writeln();
      _writeHelpAndNotes(out, option.help, option.notes);
      _writeShell(out, option.examples);
    }
  }

  /// Lists the flags and options from commands above that also work here.
  void _writeInherited(StringBuffer out, CommandDoc command) {
    if (command.inherited.isEmpty) return;

    out.writeln('### Flags and options from commands above');
    out.writeln();
    for (final item in command.inherited) {
      final flag = item.flag;
      final label = flag != null
          ? _flagLabel(flag)
          : _optionLabel(item.option!);
      final from = item.linkable
          ? '[${item.fromPath}](#${item.fromAnchor})'
          : '`${item.fromPath}`';
      final help = item.help.isEmpty ? '' : ': ${_text(item.help)}';
      out.writeln('- $label from $from$help');
    }
    out.writeln();
  }

  /// Lists the built-in flags apart from the command's own.
  void _writeGlobalFlags(StringBuffer out, CommandDoc command) {
    if (command.globalFlags.isEmpty) return;

    out.writeln('### Global flags');
    out.writeln();
    for (final flag in command.globalFlags) {
      final label = flag.short == null
          ? '`${flag.long}`'
          : '`${flag.long}`, `-${flag.short}`';
      out.writeln('- $label: ${flag.text}');
    }
    out.writeln();
  }

  /// Writes the examples as one shell block, each with its comment.
  void _writeExamples(StringBuffer out, CommandDoc command) {
    out.writeln('### Examples');
    out.writeln();
    _writeShell(out, [
      [
        for (final example in command.examples)
          [
            if (example.help.isNotEmpty) '# ${example.help}',
            example.line,
          ].join('\n'),
      ].join('\n\n'),
    ]);
  }

  /// Writes [help] as a paragraph and [notes] as a list under it.
  void _writeHelpAndNotes(StringBuffer out, String help, List<String> notes) {
    if (help.isNotEmpty) {
      out.writeln(_text(help));
      out.writeln();
    }
    for (final note in notes) {
      out.writeln('- $note');
    }
    out.writeln();
  }

  /// Writes [lines] as one shell code block.
  void _writeShell(StringBuffer out, List<String> lines) {
    out.writeln('```sh');
    lines.forEach(out.writeln);
    out.writeln('```');
    out.writeln();
  }

  /// A flag's heading, like `` `--urgent`, `-u` ``.
  String _flagLabel(FlagDoc flag) => flag.short == null
      ? '`${flag.long}`'
      : '`${flag.long}`, `-${flag.short}`';

  /// An option's heading, like `` `-text <text>`, `-T` ``.
  String _optionLabel(OptionDoc option) => option.short == null
      ? '`${option.long}`'
      : '`${option.long}`, `-${option.short}`';

  /// [text] made safe for Markdown, so `<command>` isn't read as HTML.
  static String _text(String text) =>
      text.replaceAll('<', r'\<').replaceAll('\n', ' ');

  /// [text] made safe for a table cell, so `|` doesn't start a new column.
  static String _cell(String text) => _text(text).replaceAll('|', r'\|');
}
