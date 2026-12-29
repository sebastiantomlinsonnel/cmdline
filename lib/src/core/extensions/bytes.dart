import 'dart:convert';

/// Helpers for turning raw bytes into text.
///
/// Works on any `List<int>`, including `Uint8List` and what you read from
/// a file with `readAsBytesSync()`.
///
/// ```dart
/// [72, 105].utf8Decode;     // 'Hi'
/// [255, 0, 16].toHex();     // 'ff0010'
/// [72, 105].toBase64();     // 'SGk='
/// ```
extension BytesExtensions on List<int> {
  /// Reads the bytes as UTF-8 text.
  ///
  /// Bytes that aren't valid UTF-8 become `�` instead of throwing.
  String get utf8Decode => utf8.decode(this, allowMalformed: true);

  /// Writes each byte as two hex digits, like `ff0010`.
  ///
  /// Pass [separator] to put something between bytes, such as `' '`.
  /// Pass [upperCase] for `FF0010`.
  String toHex({String separator = '', bool upperCase = false}) {
    final String hex = [
      for (final int byte in this)
        (byte & 0xFF).toRadixString(16).padLeft(2, '0'),
    ].join(separator);

    return upperCase ? hex.toUpperCase() : hex;
  }

  /// Encodes the bytes as Base64 text.
  ///
  /// Pass [urlSafe] to use `-` and `_` instead of `+` and `/`.
  String toBase64({bool urlSafe = false}) =>
      urlSafe ? base64Url.encode(this) : base64.encode(this);
}
