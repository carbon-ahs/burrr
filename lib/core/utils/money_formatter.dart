import 'package:intl/intl.dart';

/// Formats whole Taka amounts for display.
abstract final class MoneyFormatter {
  static final NumberFormat _format = NumberFormat.currency(
    locale: 'en_US',
    symbol: '৳',
    decimalDigits: 0,
  );

  static final NumberFormat _compactFormat = NumberFormat.compactCurrency(
    locale: 'en_US',
    symbol: '৳',
    decimalDigits: 0,
  );

  static String format(int amount) => _format.format(amount);

  /// Compact money labels for chart axes, for example `৳1K`.
  static NumberFormat get compactNumberFormat => _compactFormat;
}
