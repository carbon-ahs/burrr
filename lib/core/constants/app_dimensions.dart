/// Every widget dimension in the app lives here.
///
/// Widgets, pages, views, and blocs must never contain magic numbers.
/// Add new dimensions if needed
abstract final class AppDimensions {
  static const double spacingXS = 4.0;
  static const double spacingSM = 8.0;
  static const double spacingMD = 12.0;
  static const double spacingLG = 16.0;
  static const double spacingXL = 20.0;
  static const double spacingXXL = 24.0;

  static const double chartHeight = 220.0;
  static const double chartLineWidth = 3.0;
  static const double chartGridLineWidth = 0.5;
  static const double chartYAxisHeadroom = 1.2;

  static const double keypadButtonHeight = 48.0;
  static const double busyIndicatorSize = 20.0;
  static const double emptyStateImageSize = 80.0;

  static const double fabElevation = 8.0;
}
