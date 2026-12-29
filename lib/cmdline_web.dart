/// The parts of cmdline that work on every platform, including the web.
///
/// Nothing here imports `dart:io` or `dart:ffi`, so it compiles for web apps
/// as well as the Dart VM. It covers ANSI styling, the core extensions and
/// helpers, and logging (the [Logger] and `log`, `warn`, `fail` and friends).
///
/// Prompts, spinners, log files, `write`/`writeln`, the argument parser,
/// shell commands and file helpers need a real console or file system, so
/// they are only in `package:cmdline/cmdline.dart`.
library cmdline_web;

// Ansi
export 'src/ansi/ansi.dart';
export 'src/ansi/helpers/controls_helpers.dart';
export 'src/ansi/palettes/ansi_colour.dart';
export 'src/ansi/palettes/ansi_colour_rgb.dart';
export 'src/ansi/palettes/ansi_ink.dart';
export 'src/ansi/palettes/ansi_palette.dart';
export 'src/ansi/palettes/prompt_glyphs.dart';
// Core
export 'src/core/classes/moment.dart';
export 'src/core/classes/path_map.dart';
export 'src/core/classes/path_set.dart';
export 'src/core/classes/path_style.dart';
export 'src/core/classes/paths.dart';
export 'src/core/classes/radix.dart';
export 'src/core/constants/graphemes/grapheme_constants.dart';
export 'src/core/extensions/bool.dart';
export 'src/core/extensions/bytes.dart';
export 'src/core/extensions/comparable.dart';
export 'src/core/extensions/date_time.dart';
export 'src/core/extensions/double.dart';
export 'src/core/extensions/duration.dart';
export 'src/core/extensions/enum.dart';
export 'src/core/extensions/future.dart';
export 'src/core/extensions/int.dart';
export 'src/core/extensions/iterable.dart';
export 'src/core/extensions/list.dart';
export 'src/core/extensions/map.dart';
export 'src/core/extensions/num.dart';
export 'src/core/extensions/object.dart';
export 'src/core/extensions/regexp.dart';
export 'src/core/extensions/set.dart';
export 'src/core/extensions/stopwatch.dart';
export 'src/core/extensions/string.dart';
export 'src/core/extensions/uri.dart';
export 'src/core/helpers/display_width.dart';
export 'src/core/helpers/graphemes.dart';
export 'src/core/helpers/strings.dart';
// Logging
export 'src/logging/frames.dart';
export 'src/logging/level.dart';
export 'src/logging/logger.dart';
export 'src/logging/logging.dart';
