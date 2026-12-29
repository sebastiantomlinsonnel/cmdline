import 'dart:io';

import 'package:cmdline/cmdline.dart';

import 'docs_html.dart';
import 'docs_markdown.dart';
import 'docs_model.dart';

/// The kinds of file `--docs` can write.
///
/// Pick one for your program with [CLI.docsFormat].
///
/// {@category cli}
enum DocsFormat {
  /// A Markdown file, like `todo.md`, for a repository or a wiki.
  markdown('md'),

  /// An interactive web page, like `todo.html`, in the style of Swagger UI.
  ///
  /// One file with nothing to download: open it in any browser. Every
  /// command is a card that opens up to show its arguments, flags, options
  /// and examples, with a search box, light and dark themes, and a
  /// "Try it out" panel that builds a command line as you fill it in.
  html('html');

  /// The file extension, without the dot.
  final String extension;

  const DocsFormat(this.extension);
}

/// Builds docs for a command and every command inside it.
///
/// Give it the picked commands from the top down (like `[todo]` or
/// `[todo, add]`) and a [format]. The last command is documented together
/// with all of its visible sub-commands: each gets its usage, arguments,
/// flags, options and examples, both hand-written ([Command.examples]) and
/// built from the flags, options and arguments themselves.
///
/// [build] returns the text, so it is easy to test, and [write] saves it to a
/// file. [CLI.start] does both for you on `--docs`, in [CLI.docsFormat].
///
/// Hidden commands, flags and options are left out, just like in the help
/// screen.
///
/// {@category cli}
class DocsWriter {
  /// The picked commands from the top down. The last one gets the docs.
  final List<Command> commands;

  /// The kind of file to build.
  final DocsFormat format;

  /// Prepares the docs for the last command in [commands].
  const DocsWriter(this.commands, {this.format = DocsFormat.markdown});

  /// The file name the docs are saved under, like `todo.md` or
  /// `todo-add.html`.
  String get fileName =>
      '${[for (final c in commands) c.name].join('-')}.${format.extension}';

  /// Saves [build] as [fileName] in [directory] and returns the file.
  ///
  /// [directory] defaults to the current folder. An existing file is
  /// replaced. Throws a [FileSystemException] when the file can't be written.
  File write(Directory directory) {
    final folder = directory;
    final file = File('${folder.path}${Platform.pathSeparator}$fileName');
    file.writeAsStringSync(build());

    return file;
  }

  /// Builds the whole document as one string, in [format].
  String build() {
    final page = DocsPage.of(commands, extension: format.extension);

    return switch (format) {
      DocsFormat.markdown => MarkdownDocs(page).render(),
      DocsFormat.html => HtmlDocs(page).render(),
    };
  }
}
