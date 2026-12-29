import 'package:cmdline/cmdline_web.dart';

/// {@category logging}
String dev(Object? message, {String? tag, bool? showTimestamp}) =>
    _print(message, Level.dev, tag, showTimestamp);

/// {@category logging}
String trace(Object? message, {String? tag, bool? showTimestamp}) =>
    _print(message, Level.trace, tag, showTimestamp);

/// {@category logging}
String debug(Object? message, {String? tag, bool? showTimestamp}) =>
    _print(message, Level.debug, tag, showTimestamp);

/// {@category logging}
String fail(Object? message, {String? tag, bool? showTimestamp}) =>
    _print(message, Level.fail, tag, showTimestamp);

/// {@category logging}
String pass(Object? message, {String? tag, bool? showTimestamp}) =>
    _print(message, Level.pass, tag, showTimestamp);

/// {@category logging}
String warn(Object? message, {String? tag, bool? showTimestamp}) =>
    _print(message, Level.warn, tag, showTimestamp);

/// {@category logging}
String log(Object? message, {String? tag, bool? showTimestamp}) =>
    _print(message, Level.log, tag, showTimestamp);

/// Logs extra detail, but only when [Logger.debugMode] is on.
///
/// Gives back the printed line, or an empty string when debug mode is off
/// and nothing was printed.
///
/// {@category logging}
String verbose(Object? message, {String? tag, bool? showTimestamp}) {
  if (!Logger.instance.debugMode) return '';
  return _print(message, Level.verbose, tag, showTimestamp);
}

/// {@category logging}
String _print(Object? message, Level level, String? tag, bool? showTimestamp) {
  final String _message = Logger.getString(
    message,
    level,
    showTimestamp: showTimestamp,
    tag: tag,
  );
  Logger.print('$_message');
  return _message;
}
