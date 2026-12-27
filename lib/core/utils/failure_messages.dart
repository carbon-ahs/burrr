import 'package:burrr/core/error/failures.dart';

import '../constants/app_strings.dart';

/// Maps a [Failure] to a user-facing message from [AppStrings].
String failureMessage(Failure failure) {
  return switch (failure) {
    DatabaseFailure() => AppStrings.databaseFailure,
    ValidationFailure() => AppStrings.validationFailure,
    CsvFailure() => AppStrings.csvFailure,
    CategoryInUseFailure(:final entryCount) => AppStrings.categoryInUse(
      entryCount,
    ),
    EntryNotFoundFailure() => AppStrings.entryNotFound,
    UnexpectedFailure() => AppStrings.unexpectedFailure,
  };
}
