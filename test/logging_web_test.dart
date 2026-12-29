@TestOn('browser')
library;

import 'dart:async';

import 'package:cmdline/cmdline_web.dart';
import 'package:test/test.dart';

/// Runs [body] and gives back every line it sent to the console.
List<String> captured(void Function() body) {
  final List<String> lines = [];
  runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => lines.add(line),
    ),
  );
  return lines;
}

void main() {
  setUp(() {
    Logger.start();
    Logger.instance.listeners.clear();
  });

  test('logs print in the browser', () {
    final lines = captured(() => log('hi', showTimestamp: false));
    expect(lines.single.plain, 'LOG       | hi');
  });

  test('timestamps work in the browser', () {
    final lines = captured(() => log('hi'));
    expect(lines.single.plain, startsWith('['));
  });

  test('listeners and onLog get every line', () {
    final List<String> heard = [];
    Logger.instance.listeners.add(heard.add);
    Logger.start(onLog: heard.add);
    captured(() => warn('w'));
    expect(heard, hasLength(2));
  });

  test('verbose follows debugMode', () {
    expect(captured(() => verbose('hidden')), isEmpty);
    Logger.start(debugMode: true, showTimestamp: false);
    expect(captured(() => verbose('shown')).single.plain, 'VERBOSE   | shown');
  });
}
