/// Shortcuts for the most common [RegExp] jobs.
///
/// ```dart
/// final number = RegExp(r'\d+');
/// number.find('order 66 of 99');    // '66'
/// number.findAll('order 66 of 99'); // ['66', '99']
/// number.matchesWhole('123');       // true
/// number.matchesWhole('123abc');    // false
/// ```
extension RegExpExtensions on RegExp {
  /// The first matching text in [input], or null if nothing matches.
  String? find(String input) => firstMatch(input)?.group(0);

  /// Every matching text in [input].
  List<String> findAll(String input) => [
    for (final RegExpMatch match in allMatches(input)) match.group(0)!,
  ];

  /// How many times this matches in [input].
  int countIn(String input) => allMatches(input).length;

  /// Whether the whole of [input] matches, not just part of it.
  ///
  /// The pattern is checked from the very start to the very end of
  /// [input], even when this was made with `multiLine: true`.
  bool matchesWhole(String input) => RegExp(
    '^(?:$pattern)\$',
    caseSensitive: isCaseSensitive,
    unicode: isUnicode,
    dotAll: isDotAll,
  ).hasMatch(input);
}
