/// Helpers for showing an [Enum] value to people.
///
/// ```dart
/// enum Theme { darkMode, light_contrast }
/// Theme.darkMode.label;       // 'Dark mode'
/// Theme.light_contrast.label; // 'Light contrast'
/// ```
extension EnumExtensions on Enum {
  /// The value's name split into words, like `Dark mode` for `darkMode`.
  ///
  /// Works with camelCase and snake_case names.
  String get label {
    final String words = name
        .replaceAllMapped(
          RegExp('(?<=[a-z0-9])([A-Z])'),
          (match) => ' ${match[1]}',
        )
        .replaceAll('_', ' ')
        .trim()
        .toLowerCase();
    if (words.isEmpty) return words;

    return '${words[0].toUpperCase()}${words.substring(1)}';
  }
}

/// Safer ways to look up enum values by name.
///
/// ```dart
/// Theme.values.byNameOrNull('nope');          // null
/// Theme.values.byNameIgnoreCase('DARKMODE');  // Theme.darkMode
/// ```
extension EnumValuesExtensions<T extends Enum> on Iterable<T> {
  /// The value called [name], or null if there isn't one.
  ///
  /// Like [EnumByName.byName], but doesn't throw.
  T? byNameOrNull(String name) {
    for (final T value in this) {
      if (value.name == name) return value;
    }

    return null;
  }

  /// The value called [name] in any mix of upper and lower case.
  ///
  /// Gives back null if there isn't one.
  T? byNameIgnoreCase(String name) {
    final String wanted = name.toLowerCase();
    for (final T value in this) {
      if (value.name.toLowerCase() == wanted) return value;
    }

    return null;
  }
}
