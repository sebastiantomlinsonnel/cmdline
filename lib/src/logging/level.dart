/// Logger verbosity levels
///
///  {@category logging}
enum Level {
  /// White
  log,

  /// Orange
  warn,

  /// Green
  pass,

  /// Red
  fail,

  /// Green
  debug,

  /// Magenta
  trace,

  /// Black on White background
  dev,

  /// Slate grey. Only printed when `Logger.debugMode` is on.
  verbose,
}
