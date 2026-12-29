import 'package:cmdline/cmdline.dart';

// Everything the docs say, worked out once so every format says the same.
//
// Two kinds of text live here:
// * `help` fields are the developer's own words, as plain text. Renderers
//   escape them for their format.
// * `notes`, `builtIns`, `conventions` and the like are written by this
//   file. They are plain text where only backticks mean something: `x` is
//   code. Renderers turn those into their own code style.

/// Everything the docs for one command and the commands inside it show.
class DocsPage {
  /// The documented command's path, like `todo` or `todo add`.
  final String path;

  /// The name of the whole program, like `todo`.
  final String rootName;

  /// The program's version, if it has one.
  final String? version;

  /// The documented command's help text.
  final String help;

  /// Rows of "you type" and "what it means", in backtick text.
  final List<(String typed, String meaning)> conventions;

  /// The paragraph under the conventions, in backtick text.
  final String conventionsNote;

  /// The built-in flags as their label and an explanation, in backtick text.
  final List<(String label, String text)> builtIns;

  /// Every documented command, each followed by the ones inside it.
  final List<CommandDoc> commands;

  const DocsPage._({
    required this.path,
    required this.rootName,
    required this.version,
    required this.help,
    required this.conventions,
    required this.conventionsNote,
    required this.builtIns,
    required this.commands,
  });

  /// Works out the docs for the last of [picked] and everything inside it.
  ///
  /// [extension] is the docs file's extension, like `md`, used where the
  /// docs explain `--docs`.
  factory DocsPage.of(List<Command> picked, {required String extension}) =>
      _DocsBuilder(picked, extension).build();
}

/// One documented command.
class CommandDoc {
  /// The full path, like `todo add`.
  final String path;

  /// The path of the command it sits in, like `todo`. Empty for the root.
  final String parentPath;

  /// The link target of its section, like `todo-add`.
  final String anchor;

  /// How far below the documented command it is: 0 for the documented one.
  final int depth;

  /// The developer's one-line help.
  final String help;

  /// Other words that pick it, like `new`.
  final List<String> aliases;

  /// Whether it does something itself, rather than only holding commands.
  final bool runnable;

  /// Whether it only shows its help screen and holds other commands.
  final bool isGroup;

  /// The usage line, like `todo add <text> [options]`.
  final String usage;

  /// The visible commands directly inside it.
  final List<CommandDoc> children;

  /// Its arguments, in order.
  final List<ArgumentDoc> arguments;

  /// Its visible flags.
  final List<FlagDoc> flags;

  /// Its visible options.
  final List<OptionDoc> options;

  /// Flags and options of commands above that also work here.
  final List<InheritedDoc> inherited;

  /// The built-in flags that work here, like `--help` and `--verbose`.
  ///
  /// Kept apart from [flags] so they aren't mixed up with the command's own.
  final List<GlobalFlagDoc> globalFlags;

  /// Hand-written examples, then generated ones.
  final List<ExampleDoc> examples;

  const CommandDoc._({
    required this.path,
    required this.parentPath,
    required this.anchor,
    required this.depth,
    required this.help,
    required this.aliases,
    required this.runnable,
    required this.isGroup,
    required this.usage,
    required this.children,
    required this.arguments,
    required this.flags,
    required this.options,
    required this.inherited,
    required this.globalFlags,
    required this.examples,
  });
}

/// One built-in flag as it works in one command, like `--help`.
class GlobalFlagDoc {
  /// The long name, like `help`.
  final String name;

  /// The one-letter short name, like `h`, if it is free in this command.
  final String? short;

  /// What it does in this command, in backtick text.
  final String text;

  const GlobalFlagDoc._(this.name, this.short, this.text);

  /// The long form as written, like `--help`.
  String get long => '--$name';
}

/// One documented argument.
class ArgumentDoc {
  /// The name, like `key`.
  final String name;

  /// How it is written: `<key>` when required, `[key]` when not.
  final String label;

  /// The developer's help.
  final String help;

  /// Whether it must be typed.
  final bool required;

  /// Where it goes among the plain words, starting at 1.
  final int position;

  /// Rules about it, in backtick text.
  final List<String> notes;

  /// Command lines that type it.
  final List<String> examples;

  const ArgumentDoc._({
    required this.name,
    required this.label,
    required this.help,
    required this.required,
    required this.position,
    required this.notes,
    required this.examples,
  });
}

/// One documented flag.
class FlagDoc {
  /// The long name, like `urgent`.
  final String name;

  /// The one-letter short name, like `u`, if any.
  final String? short;

  /// The long form as written, like `--urgent` or `--[no-]sync`.
  final String long;

  /// The developer's help.
  final String help;

  /// Whether it is on when not typed.
  final bool defaultValue;

  /// Whether `--no-name` turns it off.
  final bool negatable;

  /// Rules about it, in backtick text.
  final List<String> notes;

  /// Command lines that type it.
  final List<String> examples;

  const FlagDoc._({
    required this.name,
    required this.short,
    required this.long,
    required this.help,
    required this.defaultValue,
    required this.negatable,
    required this.notes,
    required this.examples,
  });
}

/// One documented option.
class OptionDoc {
  /// The long name, like `priority`.
  final String name;

  /// The one-letter short name, like `P`, if any.
  final String? short;

  /// The long form as written, like `-priority <priority>`.
  final String long;

  /// The word shown for the value, like `priority` or `file`.
  final String valueName;

  /// The developer's help.
  final String help;

  /// Whether it must be typed.
  final bool required;

  /// The only values allowed. Empty means any value.
  final List<String> allowed;

  /// The value used when it isn't typed, if any.
  final String? defaultValue;

  /// Whether it can be typed more than once.
  final bool multiple;

  /// Rules about it, in backtick text.
  final List<String> notes;

  /// Command lines that type it.
  final List<String> examples;

  const OptionDoc._({
    required this.name,
    required this.short,
    required this.long,
    required this.valueName,
    required this.help,
    required this.required,
    required this.allowed,
    required this.defaultValue,
    required this.multiple,
    required this.notes,
    required this.examples,
  });
}

/// A flag or option from a command above that also works here.
class InheritedDoc {
  /// The flag, when it is one.
  final FlagDoc? flag;

  /// The option, when it is one.
  final OptionDoc? option;

  /// The path of the command that declares it, like `todo`.
  final String fromPath;

  /// The link target of that command's section.
  final String fromAnchor;

  /// Whether that command's section is in the same docs, so it can be linked.
  final bool linkable;

  const InheritedDoc._({
    this.flag,
    this.option,
    required this.fromPath,
    required this.fromAnchor,
    required this.linkable,
  });

  /// The developer's help of the flag or option.
  String get help => flag?.help ?? option!.help;
}

/// One example command line.
class ExampleDoc {
  /// What it does. May be empty.
  final String help;

  /// The whole command line, like `todo add "Buy milk" -u`.
  final String line;

  const ExampleDoc._(this.help, this.line);
}

/// Works out a [DocsPage]. All the rules about what the docs say live here.
class _DocsBuilder {
  /// The picked commands from the top down. The last one gets the docs.
  final List<Command> picked;

  /// The docs file's extension, like `md`.
  final String extension;

  _DocsBuilder(this.picked, this.extension);

  DocsPage build() {
    final root = picked.first;
    final top = picked.last;

    // Every documented command as its full chain from the root, in section
    // order: each command followed by the ones inside it.
    final chains = <List<Command>>[];
    void collect(List<Command> chain) {
      chains.add(chain);
      for (final sub in _visibleCommands(chain.last)) {
        collect([...chain, sub]);
      }
    }

    collect(picked);

    final docs = <List<Command>, CommandDoc>{};
    // Children come after their parent, so build from the end.
    for (final chain in chains.reversed) {
      docs[chain] = _command(chain, [
        for (final other in chains)
          if (other.length == chain.length + 1 && _startsWith(other, chain))
            docs[other]!,
      ]);
    }

    return DocsPage._(
      path: _path(picked),
      rootName: root.name,
      version: root is CLI ? root.version : null,
      help: top.help,
      conventions: _conventions,
      conventionsNote:
          'Arguments are matched in order: the first plain word goes to the '
          'first argument, and so on. The flags and options of a command also '
          'work in every command inside it.',
      builtIns: _builtIns(chains),
      commands: [for (final chain in chains) docs[chain]!],
    );
  }

  /// How flags, options and arguments are typed.
  static const _conventions = [
    ('`--name`', 'Turns a flag on. Flags are off unless typed.'),
    ('`-n`', 'The same flag by its short name: one lowercase letter.'),
    ('`--no-name`', 'Turns a flag off, for flags that allow it.'),
    (
      '`-name value` or `-name=value`',
      'Gives an option a value. Options use one dash.',
    ),
    ('`-N value`', 'The same option by its short name: one capital letter.'),
    ('`<word>`', 'An argument you must type.'),
    ('`[word]`', 'An argument you may leave out.'),
    (
      '`--`',
      'Stops reading flags and options. Every word after it is passed on as '
          'it is.',
    ),
  ];

  /// The flags every command understands without declaring them.
  List<(String, String)> _builtIns(List<List<Command>> chains) {
    final root = picked.first;
    final name = root.name;
    final hasCommands = _visibleCommands(root).isNotEmpty;
    final builtIns = <(String, String)>[
      (
        '`-h`, `--help`',
        'Shows the help screen of the command.'
            '${hasCommands ? ' `$name help <command>` works too.' : ''}',
      ),
    ];

    if (root.findFlag(CLI.verboseFlag.name) == null) {
      final short = _anyCommand(chains, (c) => c.findFlagByShort('v') != null)
          ? ''
          : '`-v`, ';
      builtIns.add(('$short`--verbose`', '${CLI.verboseFlag.help}.'));
    }
    if (root.findFlag(CLI.newWindowFlag.name) == null) {
      final letter = CLI.newWindowFlag.short!;
      final short =
          _anyCommand(chains, (c) => c.findFlagByShort(letter) != null)
          ? ''
          : '`-$letter`, ';
      builtIns.add((
        '$short`--${CLI.newWindowFlag.name}`',
        '${CLI.newWindowFlag.help}, which stays open when it ends.',
      ));
    }
    if (root is CLI && root.version != null) {
      builtIns.add((
        '`--version`',
        'Shows the version. Type it as `$name --version`.',
      ));
    }
    if (root.findFlag('docs') == null) {
      builtIns.add((
        '`--docs`',
        'Writes docs like these for every command to `$name.$extension` in '
            'the current folder. Type it as `$name --docs`.',
      ));
    }

    return builtIns;
  }

  /// The docs for the last command in [chain].
  CommandDoc _command(List<Command> chain, List<CommandDoc> children) {
    final command = chain.last;
    final path = _path(chain);

    return CommandDoc._(
      path: path,
      parentPath: _path(chain.sublist(0, chain.length - 1)),
      anchor: anchor(path),
      depth: chain.length - picked.length,
      help: command.help,
      aliases: command.aliases,
      runnable: command.run != null,
      isGroup: command.run == null && command.commands.isNotEmpty,
      usage: _usage(chain),
      children: children,
      arguments: _arguments(chain),
      flags: [
        for (final flag in command.flags)
          if (!flag.hidden) _flag(flag, _base(chain)),
      ],
      options: [
        for (final option in command.options)
          if (!option.hidden) _option(option, chain),
      ],
      inherited: _inherited(chain),
      globalFlags: _globalFlags(chain),
      examples: _examples(chain),
    );
  }

  /// The built-in flags that work in the last command of [chain].
  ///
  /// Mirrors the parser: a flag a command in [chain] declares itself wins
  /// over the built-in one, for its long name and its short name alike.
  /// Like the help screen, `--version` and `--docs` are only listed on the
  /// program itself.
  List<GlobalFlagDoc> _globalFlags(List<Command> chain) {
    final root = picked.first;
    final path = _path(chain);
    final isRoot = chain.length == 1;
    final inside = _visibleCommands(root).isEmpty
        ? ''
        : ' and every command inside it';

    bool declared(String name) => chain.any((c) => c.findFlag(name) != null);
    String? free(String short) =>
        chain.any((c) => c.findFlagByShort(short) != null) ? null : short;

    return [
      if (!declared(CLI.verboseFlag.name))
        GlobalFlagDoc._(
          CLI.verboseFlag.name,
          free(CLI.verboseFlag.short!),
          '${CLI.verboseFlag.help}.',
        ),
      if (!declared('help'))
        GlobalFlagDoc._('help', free('h'), 'Shows the help screen of `$path`.'),
      if (!declared(CLI.newWindowFlag.name))
        GlobalFlagDoc._(
          CLI.newWindowFlag.name,
          free(CLI.newWindowFlag.short!),
          '${CLI.newWindowFlag.help}.',
        ),
      if (isRoot && root is CLI && root.version != null)
        GlobalFlagDoc._('version', null, 'Shows the version of `$path`.'),
      if (isRoot && !declared('docs'))
        GlobalFlagDoc._(
          'docs',
          null,
          'Writes the docs of `$path`$inside to `$path.$extension` in the '
              'current folder.',
        ),
    ];
  }

  /// The docs for every argument of the last command in [chain].
  List<ArgumentDoc> _arguments(List<Command> chain) {
    final arguments = chain.last.arguments;
    final path = _path(chain);

    return [
      for (var i = 0; i < arguments.length; i++)
        ArgumentDoc._(
          name: arguments[i].name,
          label: _argumentLabel(arguments[i]),
          help: arguments[i].help,
          required: arguments[i].required,
          position: i + 1,
          notes: [
            '${arguments[i].required ? 'Required' : 'Optional'}: the '
                '${(i + 1).ordinal} plain word after `$path`.',
          ],
          // Every argument up to this one, since they are matched in order.
          examples: [
            [
              path,
              for (var j = 0; j <= i; j++) '<${arguments[j].name}>',
              ..._requiredOptionWords(chain),
            ].join(' '),
          ],
        ),
    ];
  }

  /// The docs for [flag], with examples that start with [base].
  FlagDoc _flag(Flag flag, String base) => FlagDoc._(
    name: flag.name,
    short: flag.short,
    long: flag.negatable ? '--[no-]${flag.name}' : '--${flag.name}',
    help: flag.help,
    defaultValue: flag.defaultValue,
    negatable: flag.negatable,
    notes: [
      flag.defaultValue ? 'On by default.' : 'Off unless typed.',
      if (flag.negatable) '`--no-${flag.name}` turns it off.',
    ],
    examples: [
      '$base --${flag.name}',
      if (flag.short != null) '$base -${flag.short}',
      if (flag.negatable) '$base --no-${flag.name}',
    ],
  );

  /// The docs for [option], with examples that run the last of [chain].
  OptionDoc _option(Option option, List<Command> chain) {
    final base = _base(chain, skip: option);
    final value = _sampleValue(option);

    return OptionDoc._(
      name: option.name,
      short: option.short,
      long: '-${option.name} <${option.valueName ?? option.name}>',
      valueName: option.valueName ?? option.name,
      help: option.help,
      required: option.required,
      allowed: option.allowed,
      defaultValue: option.defaultValue,
      multiple: option.multiple,
      notes: [
        option.required
            ? 'Required: the command stops with an error when it is missing.'
            : 'Optional.',
        if (option.allowed.isNotEmpty)
          'Allowed values: ${[for (final v in option.allowed) '`$v`'].join(', ')}.',
        if (option.defaultValue != null)
          'Default: `${option.defaultValue}`.'
        else if (!option.required)
          'No value unless typed.',
        if (option.multiple)
          'Can be typed more than once; every value is kept.'
        else
          'Typed more than once, the last value wins.',
      ],
      examples: [
        '$base -${option.name} $value',
        '$base -${option.name}=$value',
        if (option.short != null) '$base -${option.short} $value',
        if (option.multiple)
          '$base -${option.name} $value -${option.name} '
              '${_sampleValue(option, second: true)}',
      ],
    );
  }

  /// The flags and options from commands above that also work in [chain].
  List<InheritedDoc> _inherited(List<Command> chain) {
    if (chain.length < 2) return const [];

    // Nearest parent first; a nearer flag or option hides one with the same
    // name further up, just like the parser.
    final seen = <String>{
      for (final flag in chain.last.flags) '--${flag.name}',
      for (final option in chain.last.options) '-${option.name}',
    };
    final inherited = <InheritedDoc>[];
    for (var i = chain.length - 2; i >= 0; i--) {
      final parent = chain.sublist(0, i + 1);
      final path = _path(parent);
      // Only sections that are in these docs can be linked.
      final linkable = parent.length >= picked.length;

      for (final flag in parent.last.flags) {
        if (flag.hidden || !seen.add('--${flag.name}')) continue;
        inherited.add(
          InheritedDoc._(
            flag: _flag(flag, _base(chain)),
            fromPath: path,
            fromAnchor: anchor(path),
            linkable: linkable,
          ),
        );
      }
      for (final option in parent.last.options) {
        if (option.hidden || !seen.add('-${option.name}')) continue;
        inherited.add(
          InheritedDoc._(
            option: _option(option, chain),
            fromPath: path,
            fromAnchor: anchor(path),
            linkable: linkable,
          ),
        );
      }
    }

    return inherited;
  }

  /// The hand-written examples, then a few built from the command.
  List<ExampleDoc> _examples(List<Command> chain) {
    final command = chain.last;
    final path = _path(chain);
    final examples = <ExampleDoc>[];
    final seen = <String>{};

    void add(String help, String line) {
      if (seen.add(line)) examples.add(ExampleDoc._(help, line));
    }

    for (final example in command.examples) {
      final words = example.command.trim();
      add(example.help, words.isEmpty ? path : '$path $words');
    }

    if (command.run == null) {
      add('Show the commands inside', path);
    } else {
      add('The shortest way to run it', _base(chain));

      // Everything at once: every argument, flag and option.
      final words = [
        path,
        for (final argument in command.arguments) '<${argument.name}>',
        for (final flag in command.flags)
          if (!flag.hidden)
            if (!flag.defaultValue)
              '--${flag.name}'
            else if (flag.negatable)
              '--no-${flag.name}',
        for (final option in command.options)
          if (!option.hidden) '-${option.name} ${_sampleValue(option)}',
        ..._requiredOptionWords(chain.sublist(0, chain.length - 1)),
      ];
      add('With everything it takes', words.join(' '));
    }

    return examples;
  }

  /// The usage line, like `todo add <key> [options]`.
  ///
  /// The same shape as the one on the help screen.
  String _usage(List<Command> chain) {
    final command = chain.last;
    final usage = StringBuffer(_path(chain));
    if (_visibleCommands(command).isNotEmpty) usage.write(' <command>');
    for (final argument in command.arguments) {
      usage.write(' ${_argumentLabel(argument)}');
    }
    usage.write(' [options]');

    return usage.toString();
  }

  /// The shortest line that runs [chain]: its path, required arguments and
  /// required options.
  ///
  /// [skip] leaves out one option, for examples that type it themselves.
  String _base(List<Command> chain, {Option? skip}) => [
    _path(chain),
    for (final argument in chain.last.arguments)
      if (argument.required) '<${argument.name}>',
    ..._requiredOptionWords(chain, skip: skip),
  ].join(' ');

  /// `-name <value>` for every required option of every command in [chain].
  ///
  /// The parser checks required options of every picked command, so they are
  /// all needed for an example to work.
  List<String> _requiredOptionWords(List<Command> chain, {Option? skip}) => [
    for (final command in chain)
      for (final option in command.options)
        if (option.required && option != skip)
          '-${option.name} ${_sampleValue(option)}',
  ];

  /// A value to show in examples for [option].
  ///
  /// The first allowed value that isn't the default (or the second when
  /// [second] is set), or a placeholder like `<file>`.
  String _sampleValue(Option option, {bool second = false}) {
    final choices = [
      for (final value in option.allowed)
        if (value != option.defaultValue) value,
    ];
    if (choices.isEmpty) return '<${option.valueName ?? option.name}>';
    if (second && choices.length > 1) return choices[1];

    return choices.first;
  }

  /// How [argument] is written: `<key>` when required, `[key]` when not.
  String _argumentLabel(Argument argument) =>
      argument.required ? '<${argument.name}>' : '[${argument.name}]';

  /// The command names of [chain] joined with spaces, like `todo add`.
  String _path(List<Command> chain) =>
      [for (final command in chain) command.name].join(' ');

  /// The sub-commands of [command] that aren't hidden.
  List<Command> _visibleCommands(Command command) => [
    for (final sub in command.commands)
      if (!sub.hidden) sub,
  ];

  /// Whether [test] holds for any command above or inside the documented one.
  bool _anyCommand(List<List<Command>> chains, bool Function(Command) test) =>
      picked.any(test) || chains.any((chain) => test(chain.last));

  /// Whether [chain] begins with every command of [prefix].
  bool _startsWith(List<Command> chain, List<Command> prefix) {
    for (var i = 0; i < prefix.length; i++) {
      if (!identical(chain[i], prefix[i])) return false;
    }

    return true;
  }
}

/// The link target GitHub makes for a heading, like `todo-add`.
///
/// Lowercase, without punctuation, and with spaces turned into dashes. The
/// HTML docs use the same ids, so links work the same in both.
String anchor(String heading) => heading
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9 _-]'), '')
    .replaceAll(' ', '-');
