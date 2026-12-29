import 'package:cmdline/cmdline.dart';
import 'package:test/test.dart';

/// A small program with one command that takes words and a short option.
CLI app({List<Flag> flags = const []}) => CLI(
  name: 'app',
  flags: flags,
  commands: [
    Command(
      name: 'go',
      help: 'Go somewhere',
      options: [const Option('to', short: 'T', help: 'Where to')],
      run: (_) {},
    ),
  ],
);

ParseResult parse(List<String> args, {List<Flag> flags = const []}) =>
    Parser(app(flags: flags), args).parse();

void main() {
  group('--new-window', () {
    test('is off when not typed', () {
      final result = parse(['go', 'home']);

      expect(result.newWindowWanted, isFalse);
      expect(result.relaunchArguments, isEmpty);
    });

    test('--new-window and -n both ask for a new window', () {
      expect(parse(['go', '--new-window']).newWindowWanted, isTrue);
      expect(parse(['-n', 'go']).newWindowWanted, isTrue);
    });

    test('only the flag itself is left out of the words to run again', () {
      final result = parse(['go', '-n', 'home', '-to', '-n', '--', '-n']);

      expect(result.newWindowWanted, isTrue);
      expect(result.relaunchArguments, ['go', 'home', '-to', '-n', '--', '-n']);
      expect(result.input.option('to'), '-n');
    });

    test('takes no value', () {
      expect(() => parse(['--new-window=yes']), throwsA(isA<CLIError>()));
      expect(() => parse(['-n=yes']), throwsA(isA<CLIError>()));
    });

    test('a command\'s own -n flag wins', () {
      final result = parse(
        ['-n'],
        flags: [const Flag('name', short: 'n', help: 'Show names')],
      );

      expect(result.newWindowWanted, isFalse);
      expect(result.input.flag('name'), isTrue);
    });

    test('a command\'s own new-window flag wins', () {
      final result = parse(
        ['--new-window'],
        flags: [const Flag('new-window', help: 'My own')],
      );

      expect(result.newWindowWanted, isFalse);
      expect(result.input.flag('new-window'), isTrue);
    });

    test('the help screen lists it under Global Flags', () {
      final cli = app();
      final help = HelpPrinter([cli, cli.findCommand('go')!]).build().plain;

      expect(
        help.substring(help.indexOf('Global Flags')),
        contains('-n, --new-window'),
      );
    });

    test('the help screen drops -n when a command uses it', () {
      final cli = app(
        flags: [const Flag('name', short: 'n', help: 'Names')],
      );
      final help = HelpPrinter([cli]).build().plain;
      final global = help.substring(help.indexOf('Global Flags'));

      expect(global, contains('    --new-window'));
      expect(global, isNot(contains('-n, --new-window')));
    });

    test('the docs list it', () {
      final docs = DocsWriter([app()]).build();

      expect(docs, contains('`--new-window`'));
      expect(docs, contains('`-n`'));
    });
  });
}
