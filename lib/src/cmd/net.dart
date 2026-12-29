import 'dart:io';

import 'package:cmdline/ansi_constants.dart';
import 'package:cmdline/cmdline.dart';

/// Downloads files over HTTP, with a progress bar.
///
/// Every helper is static and needs no extra packages; it uses `dart:io`'s
/// [HttpClient]. See [fetch].
///
/// ```dart
/// await Net.fetch('https://example.com/data.json', 'data.json');
/// ```
///
/// {@category cmd}
class Net {
  const Net._();

  /// Downloads [url] and saves it to the file [saveTo].
  ///
  /// With [showProgress], a [ProgressBar] fills as the file arrives (or a
  /// spinner, if the server doesn't say how big it is). The Windows Terminal
  /// taskbar icon shows the progress too. It ends with a themed tick line, or
  /// a cross line if the download fails.
  ///
  /// Missing folders for [saveTo] are created. The download goes to a
  /// `.part` file first, so a failed download never leaves half a file at
  /// [saveTo].
  ///
  /// Throws a [FileError] if [saveTo] is already there and [overwrite] is
  /// false, and an [HttpException] if the server doesn't answer with 200 OK.
  ///
  /// ```dart
  /// await Net.fetch(
  ///   'https://storage.googleapis.com/dart-archive/channels/stable/release/latest/VERSION',
  ///   FS.join(FS.pwd, 'build', 'VERSION.json'),
  /// );
  /// ```
  static Future<void> fetch(
    String url,
    String saveTo, {
    bool showProgress = true,
    bool overwrite = false,
  }) async {
    if (!overwrite && FS.exists(saveTo))
      throw FileError('Already exists', saveTo);

    final theme = AnsiTheme.current;
    final name = FS.basename(saveTo);
    final client = HttpClient();
    final partial = File('$saveTo.part');
    ProgressBar? bar;

    try {
      final response = await (await client.getUrl(Uri.parse(url))).close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'The server answered ${response.statusCode} ${response.reasonPhrase}',
          uri: Uri.parse(url),
        );
      }

      final total = response.contentLength;
      if (showProgress) {
        if (total > 0) {
          bar = ProgressBar('Downloading $name');
        } else {
          Logger.instance.startSpinner('Downloading $name');
        }
      }

      FS.createDir(FS.dirname(saveTo));
      final sink = partial.openWrite();
      var received = 0;
      var lastPercent = -1;
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          if (bar == null) continue;

          bar.value = received / total;
          final percent = received * 100 ~/ total;
          if (percent != lastPercent) {
            lastPercent = percent;
            stdout.write(taskbarProgress(percent));
          }
        }
      } finally {
        await sink.close();
      }

      if (FS.exists(saveTo)) File(saveTo).deleteSync();
      partial.renameSync(saveTo);

      if (showProgress) {
        _endProgress(bar);
        AnsiTheme.say(theme.successLine('Downloaded ${name.bold}'));
      }
    } catch (_) {
      if (showProgress) {
        _endProgress(bar);
        AnsiTheme.say(theme.errorLine('Download failed: ${url.dim}'));
      }
      if (partial.existsSync()) partial.deleteSync();
      rethrow;
    } finally {
      client.close();
    }
  }

  /// Wipes the bar or spinner and clears the taskbar progress.
  static void _endProgress(ProgressBar? bar) {
    stdout.write(TASKBAR_CLEAR);
    if (bar != null) {
      // Leave no PASS/FAIL line from the bar; fetch prints its own.
      stdout.write('$CLEAR_LINE$SHOW_CURSOR');
    } else if (Logger.instance.isSpinning) {
      Logger.instance.stopSpinner(null, Level.log);
    }
  }
}
