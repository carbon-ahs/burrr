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

  /// Displays money coming in with an explicit plus sign, for example `+৳1,000`.
  static String formatIncome(int amount) => '+${format(amount.abs())}';

  /// Displays money going out with a minus sign, for example `-৳500`.
  static String formatExpense(int amount) => '-${format(amount.abs())}';

  /// Displays a signed total, for example `+৳1,000`, `-৳500`, or `৳0`.
  static String formatNet(int amount) {
    if (amount == 0) {
      return format(0);
    }
    return amount > 0 ? formatIncome(amount) : formatExpense(amount);
  }

  /// Compact money labels for chart axes, for example `৳1K`.
  static NumberFormat get compactNumberFormat => _compactFormat;
}
