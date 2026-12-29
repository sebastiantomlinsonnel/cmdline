/// How paths are written: which separator they use and how they start.
///
/// Give one to `Paths` to work with paths from any system, on any system.
enum PathStyle {
  /// Mac, Linux, Android and iOS: `/home/me/app.json`.
  posix('/'),

  /// Windows: `C:\Users\me\app.json`. A `/` is understood too, and upper and
  /// lower case count as the same.
  windows(r'\'),

  /// Web addresses: `https://example.com/app.json`.
  url('/');

  /// Stores the [separator] for this style.
  const PathStyle(this.separator);

  /// What goes between folders.
  final String separator;
}
