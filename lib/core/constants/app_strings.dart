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
  static const String editEntryTitle = 'Edit entry';
  static const String amountRequiredError = 'Enter an amount greater than zero';
  static const String clear = 'Clear';
  static const String backspace = 'Backspace';
  static const String keyDoubleZero = '00';
  static const String saveEntry = 'Save entry';
  static const String updateEntry = 'Update entry';
  static const String deleteEntry = 'Delete entry';
  static const String entrySaved = 'Entry saved';
  static const String entryUpdated = 'Entry updated';
  static const String entryDeleted = 'Entry deleted';
  static const String occurredAtLabel = 'Time';
  static const String paymentModeLabel = 'Payment';
  static const String paymentModeCash = 'Cash';
  static const String paymentModeCard = 'Card';
  static const String paymentModeMobileBanking = 'Mobile banking';
  static const String noteLabel = 'Note (optional)';
  static const String noteHint = 'Add a note';
  static const String incomeLabel = 'Income';
  static const String expenseLabel = 'Expense';
  static const String categoryLabel = 'Category';
  static const String othersCategoryName = 'Others';
  static const String chooseCategoryError = 'Choose an expense category';
  static const String categoriesLoadError = 'Could not load categories';
  static const String newCategory = 'New category';
  static const String deleteEntryConfirmTitle = 'Delete entry?';
  static const String deleteEntryConfirmMessage =
      'This entry will be removed from your records.';
  static const String cancel = 'Cancel';
  static const String delete = 'Delete';
  static const String save = 'Save';

  // Expense categories
  static const String expensesSection = 'Expenses';
  static const String expenseCategoriesTitle = 'Expense categories';
  static const String expenseCategoriesSubtitle =
      'Add, rename, or delete categories';
  static const String addCategory = 'Add category';
  static const String renameCategory = 'Rename category';
  static const String deleteCategory = 'Delete category';
  static const String deleteCategoryConfirmTitle = 'Delete category?';
  static const String deleteCategoryConfirmMessage =
      'This category will be removed from the category list.';
  static const String defaultCategoryTooltip = 'Default category';
  static const String categoryNameLabel = 'Category name';
  static const String categoryNameHint = 'e.g. Groceries';

  // Dashboard
  static const String dashboardTitle = 'Dashboard';
  static const String lastSevenDaysSummary = 'Last 7 days';
  static const String summaryIncome = 'Income';
  static const String summaryExpenses = 'Expenses';
  static const String summaryNet = 'Net';
  static const String recentEntries = 'Recent entries';
  static const String seeAll = 'See all';
  static const String noEntriesYet = 'No entries yet';
  static const String retry = 'Retry';
  static const String allEntriesTitle = 'All entries';
  static const String searchAmountHint = 'Search amount';
  static const String searchEntriesTooltip = 'Search entries';
  static const String filterEntriesTooltip = 'Filter entries';
  static const String sortNewestFirstTooltip = 'Sort by date: newest first';
  static const String sortOldestFirstTooltip = 'Sort by date: oldest first';
  static const String allKindsFilter = 'All';
  static const String dateRangeFilter = 'Date range';
  static const String applyFilters = 'Apply';
  static const String noMatchingEntries = 'No entries match these filters';
  static const String noMatchingEntriesImageLabel =
      'No matching entries illustration';

  // Bottom navigation
  static const String navEntries = 'Entries';
  static const String navSettings = 'Settings';

  // Settings
  static const String settingsTitle = 'Settings';
  static const String appearanceSection = 'Appearance';
  static const String darkModeLabel = 'Dark mode';
  static const String darkModeSubtitle =
      'Switch between light and dark colours';
  static const String entryFormSection = 'Entry form';
  static const String defaultEntryKindLabel = 'Default entry type';
  static const String defaultEntryKindSubtitle =
      'Preselected when adding a new entry';

  // Errors
  static const String databaseFailure =
      'Could not save data. Please try again.';
  static const String validationFailure =
      'Please check the details and try again.';
  static const String csvFailure = 'Could not read or write the CSV file.';
  static const String entryNotFound = 'This entry no longer exists.';
  static const String unexpectedFailure =
      'Something went wrong. Please try again.';

  /// Message shown when a category is still referenced by entries.
  static String categoryInUse(int entryCount) {
    final noun = entryCount == 1 ? 'entry' : 'entries';
    return 'Used by $entryCount $noun and cannot be deleted.';
  }

  /// Label for a single numeric keypad key.
  static String digit(int value) => '$value';

  /// Label for a quick-add amount chip, for example `+500`.
  static String quickAmountLabel(int amount) => '+$amount';

  /// Tooltip label for one point on the weekly chart.
  static String chartTooltip(String date, String label, String amount) =>
      '$date · $label $amount';
}
