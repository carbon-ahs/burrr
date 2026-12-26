/// Every user-facing string in the app lives here.
///
/// Widgets, pages, views, and blocs must never contain text literals. Add new
/// text here as `static const` values, or as `static String` methods when the
/// text has placeholders.
abstract final class AppStrings {
  static const String appName = 'Burrr';

  // Entry form
  static const String addEntry = 'Add entry';
  static const String newEntryTitle = 'New entry';
  static const String amountRequiredError = 'Enter an amount greater than zero';
  static const String clear = 'Clear';
  static const String backspace = 'Backspace';
  static const String keyDoubleZero = '00';
  static const String saveEntry = 'Save entry';
  static const String entrySaved = 'Entry saved';
  static const String occurredAtLabel = 'Time';
  static const String paymentModeLabel = 'Payment';
  static const String paymentModeCash = 'Cash';
  static const String paymentModeCard = 'Card';
  static const String paymentModeMobileBanking = 'Mobile banking';
  static const String noteLabel = 'Note (optional)';
  static const String noteHint = 'Add a note';

  // Dashboard
  static const String dashboardTitle = 'Dashboard';
  static const String lastSevenDaysIncome = 'Last 7 days income';
  static const String recentPayments = 'Recent payments';
  static const String seeAll = 'See all';
  static const String noPaymentsYet = 'No payments yet';
  static const String retry = 'Retry';
  static const String allPaymentsTitle = 'All payments';

  // Bottom navigation
  static const String navEntries = 'Entries';
  static const String navSettings = 'Settings';

  // Settings
  static const String settingsTitle = 'Settings';
  static const String appearanceSection = 'Appearance';
  static const String darkModeLabel = 'Dark mode';
  static const String darkModeSubtitle =
      'Switch between light and dark colours';

  // Errors
  static const String databaseFailure =
      'Could not save data. Please try again.';
  static const String validationFailure =
      'Please check the details and try again.';
  static const String csvFailure = 'Could not read or write the CSV file.';
  static const String unexpectedFailure =
      'Something went wrong. Please try again.';

  /// Label for a single numeric keypad key.
  static String digit(int value) => '$value';

  /// Label for a quick-add amount chip, for example `+500`.
  static String quickAmountLabel(int amount) => '+$amount';

  /// Tooltip label for one point on the weekly income chart.
  static String chartTooltip(String date, String amount) => '$date · $amount';
}
