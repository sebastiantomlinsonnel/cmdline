import '../../../cmdline.dart';

/// Thrown by [Shell] when a command in a script fails.
///
/// Its message shows the [command], the exit code and what the command
/// printed as errors. It is a [ProcessFailed], so code that catches those
/// catches this too.
///
/// ```dart
/// try {
///   await Shell().run('git pull');
/// } on ShellException catch (error) {
///   fail('${error.command} failed with exit code ${error.result.exitCode}');
/// }
/// ```
///
/// {@category cmd}
class ShellException extends ProcessFailed {
  /// The command that failed.
  final String command;

  /// Creates the error for [command], which failed with [result].
  const ShellException(this.command, super.result);

  @override
  String toString() => 'Command failed: $command\n${super.toString()}';
}
