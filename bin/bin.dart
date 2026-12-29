import 'package:cmdline/cmdline.dart';

Future<void> main(List<String> args) async {
  final CLI cli = CLI(
    name: 'CLI',
    commands: [
      Command(name: 'print', run: (input) => logging()),
      Command(name: 'times', run: (input) => timeFormats()),
    ],
  );
  await cli.start(args);
}

void logging() {
  Logger.start(debugMode: true);
  final LogFile logFile = LogFile(
    r"X:\Flutter\cmdline\log.log",
    append: false,
    includeAnsi: false,
  );
  logFile.open();
  log('A log message');
  verbose("A verbose message");
  debug('A debug message');
  fail('A fail message');
  pass('A pass message');
  trace("A trace message");
  warn("A trace message");
  dev("A dev message");
  logFile.close();
  trace('This should not be saved');
}

void timeFormats() {
  final Moment time = Moment.now();

  trace(TimeFormat.worded.format(time), tag: 'worded');
  trace(TimeFormat.time24.format(time), tag: 'time24');
  trace(TimeFormat.time12.format(time), tag: 'time12');
  trace(TimeFormat.isoDate.format(time), tag: 'isoDate');
  trace(TimeFormat.isoDateTime.format(time), tag: 'isoDateTime');
  trace(TimeFormat.date.format(time), tag: 'dateUk');
  trace(TimeFormat.shortDate.format(time), tag: 'shortDate');
  trace(TimeFormat.longDate.format(time), tag: 'longDate');
  trace(TimeFormat.fullDate.format(time), tag: 'fullDate');
  trace(TimeFormat.dayMonth.format(time), tag: 'dayMonth');
  trace(TimeFormat.monthYear.format(time), tag: 'monthYear');
  trace(TimeFormat.spokenDate.format(time), tag: 'spokenDate');
  trace(TimeFormat.shortTime24.format(time), tag: 'shortTime24');
  trace(TimeFormat.shortTime12.format(time), tag: 'shortTime12');
  trace(TimeFormat.dateTime.format(time), tag: 'dateTime');
  trace(TimeFormat.log.format(time), tag: 'log');
  trace(TimeFormat.fileSafe.format(time), tag: 'fileSafe');
  trace(TimeFormat.friendly.format(time), tag: 'friendly');
}
