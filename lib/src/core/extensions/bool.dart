/// Helpers for [bool] values that might be null.
///
/// A null value is treated as `false` unless you say otherwise.
///
/// ```dart
/// bool? verbose;
/// verbose.validate();      // false
/// true.toYesNo();          // 'Yes'
/// false.pick('on', 'off'); // 'off'
/// ```
extension BoolExtensions on bool? {
  /// Returns this value, or [value] when it is null.
  ///
  /// [value] defaults to `false`.
  bool validate({bool value = false}) => this ?? value;

  /// Whether this value is `true`.
  ///
  /// Null counts as not true.
  bool get isTrue => this ?? false;

  /// Whether this value is `false`.
  ///
  /// Null counts as not false.
  bool get isFalse => !(this ?? true);

  /// The opposite value.
  ///
  /// Null is treated as `false`, so it becomes `true`.
  bool get toggled => !validate();

  /// Turns this into a number.
  ///
  /// `true` gives `1`; `false` and null give `0`.
  int toInt() => validate() ? 1 : 0;

  /// Picks [whenTrue] or [whenFalse] based on this value.
  ///
  /// Null picks [whenFalse].
  ///
  /// ```dart
  /// isOnline.pick('online', 'offline');
  /// ```
  T pick<T>(T whenTrue, T whenFalse) => validate() ? whenTrue : whenFalse;

  /// Gives back `'Yes'` or `'No'`.
  ///
  /// Pass [yes] and [no] to use different words.
  String toYesNo({String yes = 'Yes', String no = 'No'}) => pick(yes, no);

  /// Gives back `'On'` or `'Off'`.
  ///
  /// Pass [on] and [off] to use different words.
  String toOnOff({String on = 'On', String off = 'Off'}) => pick(on, off);
}
