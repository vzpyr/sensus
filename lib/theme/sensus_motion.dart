/// Design tokens for animation durations.
abstract final class SensusMotion {
  static const Duration instant = Duration.zero;
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration standard = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 220);
  static const Duration moderate = Duration(milliseconds: 250);
  static const Duration emphasized = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 300);
  static const Duration slower = Duration(milliseconds: 320);
}
