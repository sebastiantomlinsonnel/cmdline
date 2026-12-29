/// Shell helpers: run programs, work with files and download things.
///
/// Everything here works on Windows, Mac and Linux, with no packages to add:
///
/// * [Shell] (and the quick [run]) runs scripts line by line in PowerShell,
///   cmd, bash or sh, with helpers like [shellSplit] and [shellJoin].
/// * [CMD] finds and runs programs, opens new terminal tabs and windows,
///   and restarts your app as administrator.
/// * [FS] copies, moves, finds and deletes files and folders, and joins and
///   splits paths.
/// * [Net] downloads files with a progress bar.
/// * [delay] waits for a number of seconds.
///
/// Problems come back as a [FileError] (file helpers) or a [ProcessFailed]
/// (programs that didn't work). A failing [Shell] script throws a
/// [ShellException], which is a [ProcessFailed] too.
///
/// ```dart
/// import 'package:cmdline/cmd.dart';
///
/// Future<void> main() async {
///   FS.copyTree('assets', FS.join('build', 'assets'));
///   await Net.fetch('https://example.com/data.json', 'build/data.json');
///   await CMD.openWithDefaultApp('build');
/// }
/// ```
library cmd;

export 'src/cmd/cmd.dart';
export 'src/cmd/shell.dart';
export 'src/cmd/types/file_error.dart';
export 'src/cmd/types/process_failed.dart';
export 'src/cmd/types/shell_exception.dart';
export 'src/core/extensions/process_result.dart';
