import 'docs_html_assets.dart';
import 'docs_model.dart';

/// Writes a [DocsPage] as one interactive web page, like Swagger UI.
///
/// Everything (styles and script) is inside the page, so it works offline
/// and straight from disk. All content is plain HTML, so the page still reads
/// fine without its script; the script adds searching, the light and dark
/// switch, copy buttons and the "Try it out" command builder.
class HtmlDocs {
  /// What to write.
  final DocsPage page;

  /// Prepares to write [page].
  const HtmlDocs(this.page);

  /// The whole page as one string.
  String render() {
    final out = StringBuffer();

    out
      ..writeln('<!doctype html>')
      ..writeln('<html lang="en">')
      ..writeln('<head>')
      ..writeln('<meta charset="utf-8">')
      ..writeln(
        '<meta name="viewport" content="width=device-width, initial-scale=1">',
      )
      ..writeln('<meta name="generator" content="cmdline --docs">')
      ..writeln('<title>${_esc(page.path)} · command reference</title>')
      ..writeln('<style>$docsCss</style>')
      ..writeln('</head>')
      ..writeln('<body>');

    _writeTopBar(out);
    out.writeln('<div class="layout">');
    _writeSidebar(out);
    out.writeln('<main id="main">');
    _writeIntro(out);
    _writeConventions(out);
    for (final command in page.commands) {
      _writeCard(out, command);
    }
    out
      ..writeln('<p class="empty" hidden>No commands match your filter.</p>')
      ..writeln(
        '<footer>Written by <code>${_esc(page.path)} --docs</code>.</footer>',
      )
      ..writeln('</main>')
      ..writeln('</div>')
      ..writeln('<script>$docsJs</script>')
      ..writeln('</body>')
      ..writeln('</html>');

    return out.toString();
  }

  /// The bar along the top: name, version, filter box and theme switch.
  void _writeTopBar(StringBuffer out) {
    final version = page.version;
    out
      ..writeln('<header class="topbar">')
      ..writeln('<a class="brand" href="#">')
      ..writeln('<span class="logo" aria-hidden="true">&gt;_</span>')
      ..writeln('<span class="brand-name">${_esc(page.rootName)}</span>');
    if (version != null) {
      out.writeln('<span class="pill">v${_esc(version)}</span>');
    }
    out
      ..writeln('</a>')
      ..writeln('<label class="search">')
      ..writeln('<span class="sr-only">Filter</span>')
      ..writeln(
        '<input id="filter" type="search" autocomplete="off" '
        'placeholder="Filter commands, flags and options">',
      )
      ..writeln('<kbd aria-hidden="true">/</kbd>')
      ..writeln('</label>')
      ..writeln(
        '<button id="theme" class="icon-btn" type="button" '
        'title="Switch light and dark" aria-label="Switch light and dark">'
        '<svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true">'
        '<path fill="currentColor" d="M12 3a9 9 0 1 0 9 9 7 7 0 0 1-9-9Z"/>'
        '</svg></button>',
      )
      ..writeln('</header>');
  }

  /// The command tree down the left side.
  void _writeSidebar(StringBuffer out) {
    out
      ..writeln('<nav class="sidebar" aria-label="Commands">')
      ..writeln('<ul>')
      ..writeln(
        '<li><a class="side-link" href="#how-to-type-things" '
        'data-for="how-to-type-things">How to type things</a></li>',
      )
      ..writeln('</ul>')
      ..writeln('<p class="side-title">Commands</p>')
      ..writeln('<ul>');
    for (final command in page.commands) {
      final name = command.path.split(' ').last;
      out.writeln(
        '<li><a class="side-link" href="#${command.anchor}" '
        'data-for="${command.anchor}" title="${_esc(command.path)}" '
        'style="--depth:${command.depth}">'
        '<span class="dot ${_kind(command)}"></span>${_esc(name)}</a></li>',
      );
    }
    out
      ..writeln('</ul>')
      ..writeln('</nav>');
  }

  /// The title, help text and expand and collapse buttons.
  void _writeIntro(StringBuffer out) {
    out
      ..writeln('<section class="intro">')
      ..writeln('<h1><code>${_esc(page.path)}</code></h1>');
    if (page.help.isNotEmpty) {
      out.writeln('<p class="lead">${_inline(page.help)}</p>');
    }
    out
      ..writeln('<div class="intro-actions">')
      ..writeln(
        '<button type="button" class="btn ghost" data-all="open">'
        'Expand all</button>',
      )
      ..writeln(
        '<button type="button" class="btn ghost" data-all="close">'
        'Collapse all</button>',
      )
      ..writeln('</div>')
      ..writeln('</section>');
  }

  /// The panel explaining how things are typed, and the built-in flags.
  void _writeConventions(StringBuffer out) {
    out
      ..writeln('<details class="panel" id="how-to-type-things">')
      ..writeln(
        '<summary><span class="panel-title">How to type things</span>'
        '<span class="chev" aria-hidden="true"></span></summary>',
      )
      ..writeln('<div class="panel-body">')
      ..writeln('<table class="grid">')
      ..writeln(
        '<thead><tr><th>You type</th><th>What it means</th></tr></thead>',
      )
      ..writeln('<tbody>');
    for (final (typed, meaning) in page.conventions) {
      out.writeln(
        '<tr><td>${_inline(typed)}</td><td>${_inline(meaning)}</td></tr>',
      );
    }
    out
      ..writeln('</tbody>')
      ..writeln('</table>')
      ..writeln('<p>${_inline(page.conventionsNote)}</p>')
      ..writeln('<h3>Global flags</h3>')
      ..writeln('<p>These work with every command:</p>')
      ..writeln('<dl class="builtins">');
    for (final (label, text) in page.builtIns) {
      out.writeln('<dt>${_inline(label)}</dt><dd>${_inline(text)}</dd>');
    }
    out
      ..writeln('</dl>')
      ..writeln('</div>')
      ..writeln('</details>');
  }

  /// One collapsible card for [command], like an operation in Swagger UI.
  void _writeCard(StringBuffer out, CommandDoc command) {
    final kind = _kind(command);
    out
      ..writeln(
        '<details class="op $kind" id="${command.anchor}" '
        'data-search="${_esc(_searchText(command))}">',
      )
      ..write('<summary>')
      ..write(
        '<span class="badge">${command.runnable ? 'RUN' : 'GROUP'}</span>',
      )
      ..write('<code class="op-path">${_esc(command.path)}</code>');
    if (command.help.isNotEmpty) {
      out.write('<span class="op-summary">${_inline(command.help)}</span>');
    }
    for (final alias in command.aliases) {
      out.write(
        '<span class="chip" title="Also typed as">${_esc(alias)}</span>',
      );
    }
    out
      ..writeln('<span class="chev" aria-hidden="true"></span></summary>')
      ..writeln('<div class="op-body">');

    if (command.aliases.isNotEmpty) {
      final aliases = [
        for (final a in command.aliases)
          '<code>${_esc('${command.parentPath} $a')}</code>',
      ];
      out.writeln('<p>Can also be typed as ${aliases.join(', ')}.</p>');
    }
    if (command.isGroup) {
      out.writeln(
        '<p class="muted">On its own it shows its help screen; pick one of '
        'its commands to do something.</p>',
      );
    }

    out.writeln('<h3>Usage</h3>');
    _writeCode(out, [command.usage]);

    _writeSubCommands(out, command);
    _writeParameters(out, command);
    _writeExamples(out, command);
    if (command.runnable) _writeTryIt(out, command);

    out
      ..writeln('</div>')
      ..writeln('</details>');
  }

  /// The table of commands inside [command].
  void _writeSubCommands(StringBuffer out, CommandDoc command) {
    if (command.children.isEmpty) return;

    out
      ..writeln('<h3>Commands</h3>')
      ..writeln('<table class="grid">')
      ..writeln(
        '<thead><tr><th>Command</th><th>Also typed as</th>'
        '<th>What it does</th></tr></thead>',
      )
      ..writeln('<tbody>');
    for (final sub in command.children) {
      final aliases = [
        for (final a in sub.aliases) '<span class="chip">${_esc(a)}</span>',
      ].join(' ');
      out.writeln(
        '<tr><td><a href="#${sub.anchor}"><span class="dot ${_kind(sub)}">'
        '</span><code>${_esc(sub.path)}</code></a></td><td>$aliases</td>'
        '<td>${_inline(sub.help)}</td></tr>',
      );
    }
    out
      ..writeln('</tbody>')
      ..writeln('</table>');
  }

  /// The parameters table: arguments, flags, options and inherited ones.
  void _writeParameters(StringBuffer out, CommandDoc command) {
    if (command.arguments.isEmpty &&
        command.flags.isEmpty &&
        command.options.isEmpty &&
        command.inherited.isEmpty &&
        command.globalFlags.isEmpty) {
      return;
    }

    out
      ..writeln('<h3>Parameters</h3>')
      ..writeln('<table class="grid params">')
      ..writeln('<thead><tr><th>Name</th><th>Description</th></tr></thead>')
      ..writeln('<tbody>');

    if (command.arguments.isNotEmpty) _groupRow(out, 'Arguments');
    for (final argument in command.arguments) {
      _paramRow(
        out,
        name: '<code>${_esc(argument.label)}</code>',
        required: argument.required,
        kind: 'argument · position ${argument.position}',
        help: argument.help,
        notes: argument.notes,
        examples: argument.examples,
      );
    }

    if (command.flags.isNotEmpty) _groupRow(out, 'Flags');
    for (final flag in command.flags) {
      _flagRow(out, flag);
    }

    if (command.options.isNotEmpty) _groupRow(out, 'Options');
    for (final option in command.options) {
      _optionRow(out, option);
    }

    if (command.inherited.isNotEmpty) {
      _groupRow(out, 'From commands above');
    }
    for (final item in command.inherited) {
      final from = item.linkable
          ? '<a href="#${item.fromAnchor}">${_esc(item.fromPath)}</a>'
          : _esc(item.fromPath);
      final flag = item.flag;
      if (flag != null) {
        _flagRow(out, flag, from: from);
      } else {
        _optionRow(out, item.option!, from: from);
      }
    }

    // Built-in flags last and apart, so they aren't mixed up with the
    // command's own.
    if (command.globalFlags.isNotEmpty) _groupRow(out, 'Global flags');
    for (final flag in command.globalFlags) {
      _paramRow(
        out,
        name: _withShort(flag.long, flag.short),
        required: false,
        kind: 'global flag',
        help: flag.text,
        notes: const [],
        examples: const [],
      );
    }

    out
      ..writeln('</tbody>')
      ..writeln('</table>');
  }

  /// A row for [flag]. [from] names the command above that declares it.
  void _flagRow(StringBuffer out, FlagDoc flag, {String? from}) => _paramRow(
    out,
    name: _withShort(flag.long, flag.short),
    required: false,
    kind: 'flag · on/off',
    from: from,
    help: flag.help,
    notes: flag.notes,
    examples: flag.examples,
  );

  /// A row for [option]. [from] names the command above that declares it.
  void _optionRow(StringBuffer out, OptionDoc option, {String? from}) {
    final allowed = option.allowed.isEmpty
        ? ''
        : '<div class="chips">${[for (final v in option.allowed) '<span class="chip${v == option.defaultValue ? ' default' : ''}">'
                '${_esc(v)}</span>'].join(' ')}</div>';
    _paramRow(
      out,
      name: _withShort(option.long, option.short),
      required: option.required,
      kind: 'option${option.multiple ? ' · repeatable' : ''}',
      from: from,
      help: option.help,
      notes: option.notes,
      examples: option.examples,
      extra: allowed,
    );
  }

  /// A heading row inside the parameters table.
  void _groupRow(StringBuffer out, String title) =>
      out.writeln('<tr class="group"><th colspan="2">$title</th></tr>');

  /// One row of the parameters table.
  ///
  /// [name] is already HTML; [help] is the developer's own text.
  void _paramRow(
    StringBuffer out, {
    required String name,
    required bool required,
    required String kind,
    String? from,
    required String help,
    required List<String> notes,
    required List<String> examples,
    String extra = '',
  }) {
    out
      ..write('<tr><td class="p-name">$name')
      ..write(required ? '<span class="req">* required</span>' : '')
      ..write('<div class="p-kind">$kind</div>')
      ..write(from == null ? '' : '<div class="p-from">from $from</div>')
      ..write('</td><td class="p-desc">');
    if (help.isNotEmpty) out.write('<p>${_inline(help)}</p>');
    out.write(extra);
    if (notes.isNotEmpty) {
      out.write('<ul class="notes">');
      for (final note in notes) {
        out.write('<li>${_inline(note)}</li>');
      }
      out.write('</ul>');
    }
    if (examples.isNotEmpty) _writeCode(out, examples, small: true);
    out.writeln('</td></tr>');
  }

  /// The examples, each with its explanation and a copy button.
  void _writeExamples(StringBuffer out, CommandDoc command) {
    out
      ..writeln('<h3>Examples</h3>')
      ..writeln('<div class="examples">');
    for (final example in command.examples) {
      out.writeln('<div class="example">');
      if (example.help.isNotEmpty) {
        out.writeln('<p class="ex-help">${_inline(example.help)}</p>');
      }
      _writeCode(out, [example.line]);
      out.writeln('</div>');
    }
    out.writeln('</div>');
  }

  /// The "Try it out" panel: a form that builds a command line.
  ///
  /// Each field carries `data-` attributes the script reads to build the
  /// line, so the script needs no other copy of the docs.
  void _writeTryIt(StringBuffer out, CommandDoc command) {
    final id = command.anchor;
    out
      ..writeln('<details class="try" data-path="${_esc(command.path)}">')
      ..writeln(
        '<summary><span class="btn">Try it out</span>'
        '<span class="muted">Fill in the fields to build a command line.'
        '</span></summary>',
      )
      ..writeln('<div class="try-body">')
      ..writeln('<form class="try-form" autocomplete="off">');

    if (command.arguments.isNotEmpty) {
      out.writeln('<fieldset><legend>Arguments</legend>');
      for (final argument in command.arguments) {
        final fieldId = '$id--argument-${argument.name}';
        out
          ..writeln(
            '<div class="field" data-kind="argument" '
            'data-name="${_esc(argument.name)}" '
            'data-required="${argument.required}">',
          )
          ..writeln(
            '<label for="${_esc(fieldId)}"><code>${_esc(argument.label)}</code>'
            '${argument.required ? ' <span class="req">*</span>' : ''}</label>',
          )
          ..writeln(
            '<input id="${_esc(fieldId)}" type="text" '
            'placeholder="${_esc(argument.name)}">',
          );
        _fieldHelp(out, argument.help);
        out.writeln('</div>');
      }
      out.writeln('</fieldset>');
    }

    final flags = [
      for (final flag in command.flags) (flag, null),
      for (final item in command.inherited)
        if (item.flag != null) (item.flag!, item.fromPath),
    ];
    if (flags.isNotEmpty) {
      out.writeln('<fieldset><legend>Flags</legend>');
      for (final (flag, from) in flags) {
        _flagField(out, id, flag, from);
      }
      out.writeln('</fieldset>');
    }

    final options = [
      for (final option in command.options) (option, null),
      for (final item in command.inherited)
        if (item.option != null) (item.option!, item.fromPath),
    ];
    if (options.isNotEmpty) {
      out.writeln('<fieldset><legend>Options</legend>');
      for (final (option, from) in options) {
        _optionField(out, id, option, from);
      }
      out.writeln('</fieldset>');
    }

    // Of the global flags only --verbose changes how a command runs;
    // --help, --version and --docs would replace the run, so they stay out.
    final verbose = command.globalFlags
        .where((flag) => flag.name == 'verbose')
        .firstOrNull;
    if (verbose != null) {
      final fieldId = '$id--global-verbose';
      out
        ..writeln('<fieldset><legend>Global flags</legend>')
        ..writeln(
          '<div class="field check" data-kind="flag" data-name="verbose"'
          '${_shortAttr(verbose.short)}>',
        )
        ..writeln(
          '<label for="${_esc(fieldId)}"><input id="${_esc(fieldId)}" '
          'type="checkbox"> <code>--verbose</code></label>',
        );
      _fieldHelp(out, verbose.text);
      out
        ..writeln('</div>')
        ..writeln('</fieldset>');
    }

    out
      ..writeln('</form>')
      ..writeln('<div class="try-result">')
      ..writeln('<div class="try-tools">')
      ..writeln(
        '<label class="toggle"><input type="checkbox" class="use-short"> '
        'Use short names</label>',
      )
      ..writeln('<button type="button" class="btn ghost reset">Reset</button>')
      ..writeln('</div>')
      ..writeln('<p class="label">Command line</p>');
    _writeCode(out, [command.path], live: true);
    out
      ..writeln('<ul class="problems" hidden></ul>')
      ..writeln('</div>')
      ..writeln('</div>')
      ..writeln('</details>');
  }

  /// A "Try it out" field for [flag]: a checkbox, or a three-way choice when
  /// it can be turned off.
  void _flagField(StringBuffer out, String id, FlagDoc flag, String? from) {
    final fieldId = '$id--flag-${flag.name}';
    out.writeln(
      '<div class="field${flag.negatable ? '' : ' check'}" data-kind="flag" '
      'data-name="${_esc(flag.name)}"${_shortAttr(flag.short)}>',
    );
    if (flag.negatable) {
      out
        ..writeln(
          '<label for="${_esc(fieldId)}"><code>${_esc(flag.long)}</code>'
          '${_fromNote(from)}</label>',
        )
        ..writeln('<select id="${_esc(fieldId)}">')
        ..writeln(
          '<option value="" selected>Not typed (${flag.defaultValue ? 'on' : 'off'}'
          ' by default)</option>',
        )
        ..writeln('<option value="on">--${_esc(flag.name)}</option>')
        ..writeln('<option value="off">--no-${_esc(flag.name)}</option>')
        ..writeln('</select>');
    } else {
      out.writeln(
        '<label for="${_esc(fieldId)}"><input id="${_esc(fieldId)}" '
        'type="checkbox"> <code>${_esc(flag.long)}</code>'
        '${_fromNote(from)}</label>',
      );
    }
    _fieldHelp(out, flag.help);
    out.writeln('</div>');
  }

  /// A "Try it out" field for [option]: a list of choices when only some
  /// values are allowed, a text box otherwise, and more rows when it can
  /// repeat.
  void _optionField(
    StringBuffer out,
    String id,
    OptionDoc option,
    String? from,
  ) {
    final fieldId = '$id--option-${option.name}';
    final defaultValue = option.defaultValue;
    out
      ..writeln(
        '<div class="field" data-kind="option" '
        'data-name="${_esc(option.name)}"${_shortAttr(option.short)} '
        'data-value="${_esc(option.valueName)}" '
        'data-required="${option.required}"'
        '${defaultValue == null ? '' : ' data-default="${_esc(defaultValue)}"'}'
        '${option.multiple ? ' data-multiple="true"' : ''}>',
      )
      ..writeln(
        '<label for="${_esc(fieldId)}"><code>${_esc(option.long)}</code>'
        '${option.required ? ' <span class="req">*</span>' : ''}'
        '${_fromNote(from)}</label>',
      )
      ..writeln('<div class="values"><div class="value-row">');

    if (option.allowed.isNotEmpty) {
      out.writeln('<select id="${_esc(fieldId)}">');
      if (defaultValue == null || !option.allowed.contains(defaultValue)) {
        out.writeln(
          '<option value="" selected>'
          '${option.required ? 'Pick one' : 'Not typed'}</option>',
        );
      }
      for (final value in option.allowed) {
        final isDefault = value == defaultValue;
        out.writeln(
          '<option value="${_esc(value)}"${isDefault ? ' selected' : ''}>'
          '${_esc(value)}${isDefault ? ' (default)' : ''}</option>',
        );
      }
      out.writeln('</select>');
    } else {
      final placeholder = defaultValue == null
          ? option.valueName
          : '${option.valueName} (default: $defaultValue)';
      out.writeln(
        '<input id="${_esc(fieldId)}" type="text" '
        'placeholder="${_esc(placeholder)}">',
      );
    }

    out.writeln('</div></div>');
    if (option.multiple) {
      out.writeln(
        '<button type="button" class="btn ghost small add-value">'
        '+ Add another</button>',
      );
    }
    _fieldHelp(out, option.help);
    out.writeln('</div>');
  }

  /// The help line under a "Try it out" field.
  void _fieldHelp(StringBuffer out, String help) {
    if (help.isNotEmpty) out.writeln('<small>${_inline(help)}</small>');
  }

  /// A note that a field comes from a command above, like "from todo".
  String _fromNote(String? from) =>
      from == null ? '' : ' <span class="muted">from ${_esc(from)}</span>';

  /// The `data-short` attribute for a short name, if there is one.
  String _shortAttr(String? short) =>
      short == null ? '' : ' data-short="${_esc(short)}"';

  /// Writes [lines] as a code block with a copy button.
  ///
  /// [live] marks the block the "Try it out" panel writes into.
  void _writeCode(
    StringBuffer out,
    List<String> lines, {
    bool small = false,
    bool live = false,
  }) {
    final classes = ['code', if (small) 'small', if (live) 'live'].join(' ');
    out.writeln(
      '<div class="$classes"><pre><code${live ? ' class="built"' : ''}>'
      '${_esc(lines.join('\n'))}</code></pre>'
      '<button type="button" class="copy">Copy</button></div>',
    );
  }

  /// A long name with its short one after it, as HTML.
  String _withShort(String long, String? short) => short == null
      ? '<code>${_esc(long)}</code>'
      : '<code>${_esc(long)}</code>, <code>-${_esc(short)}</code>';

  /// `run` for commands that do something, `group` for ones that only hold
  /// other commands. Picks the colours.
  String _kind(CommandDoc command) => command.runnable ? 'run' : 'group';

  /// The lowercase words the filter box looks through for [command].
  String _searchText(CommandDoc command) => [
    command.path,
    command.help,
    ...command.aliases,
    for (final a in command.arguments) ...[a.name, a.help],
    for (final f in command.flags) ...[f.name, f.help],
    for (final o in command.options) ...[o.name, o.help, ...o.allowed],
    for (final e in command.examples) ...[e.help, e.line],
  ].join(' ').toLowerCase();

  /// [text] escaped for HTML, with `code` in backticks turned into code.
  static String _inline(String text) =>
      _esc(text)
          .replaceAllMapped(RegExp('`([^`]+)`'), (m) => '<code>${m[1]}</code>');

  /// [text] made safe to put in HTML, inside tags or attributes.
  static String _esc(String text) => text
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');
}
