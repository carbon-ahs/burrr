import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/utils/failure_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(failureMessage, () {
    test('maps each failure to its AppStrings message', () {
      expect(
        failureMessage(const DatabaseFailure('disk full')),
        AppStrings.databaseFailure,
      );
      expect(
        failureMessage(const ValidationFailure('invalid')),
        AppStrings.validationFailure,
      );
      expect(
        failureMessage(const CsvFailure('bad csv')),
        AppStrings.csvFailure,
      );
      expect(
        failureMessage(const EntryNotFoundFailure('missing')),
        AppStrings.entryNotFound,
      );
      expect(
        failureMessage(const UnexpectedFailure('boom')),
        AppStrings.unexpectedFailure,
      );
    });

    test('maps CategoryInUseFailure to a message with the entry count', () {
      expect(
        failureMessage(const CategoryInUseFailure(1)),
        AppStrings.categoryInUse(1),
      );
      expect(
        failureMessage(const CategoryInUseFailure(4)),
        contains('4 entries'),
      );
      expect(AppStrings.categoryInUse(1), contains('1 entry '));
    });
  });
}
