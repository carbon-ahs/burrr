/// Numeric and text limits shared by domain validation and the UI.
abstract final class InputLimits {
  /// Largest amount accepted in whole Taka.
  static const int maxAmount = 999999999;

  /// Largest note length accepted for an entry.
  static const int maxNoteLength = 500;

  /// Largest name length accepted for an expense category.
  static const int maxCategoryNameLength = 40;
}
