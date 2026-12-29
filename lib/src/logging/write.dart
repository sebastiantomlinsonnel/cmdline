import 'dart:io';

/// Writes [data] to stdout without a newline, and gives it back as a string.
///
/// Needs `dart:io`, so it isn't available on the web.
///
/// {@category logging}
String write(Object? data) {
  final String _data = data.toString();
  stdout.write(_data);
  return _data;
}

/// Writes [data] to stdout with a newline, and gives it back as a string.
///
/// Needs `dart:io`, so it isn't available on the web.
///
/// {@category logging}
String writeln(Object? data) {
  final String _data = data.toString();
  stdout.writeln(_data);
  return _data;
}
