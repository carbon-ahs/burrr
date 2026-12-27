import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:burrr/features/settings/domain/repositories/entry_defaults_repository.dart';
import 'package:burrr/features/settings/domain/usecases/get_default_entry_kind.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryDefaultsRepository extends Mock
    implements EntryDefaultsRepository {}

void main() {
  group(GetDefaultEntryKind, () {
    late _MockEntryDefaultsRepository repository;

    setUp(() {
      repository = _MockEntryDefaultsRepository();
    });

    test('returns the default entry kind from the repository', () async {
      when(() => repository.getDefaultEntryKind()).thenAnswer(
        (_) async =>
            const Right<Failure, DefaultEntryKind>(DefaultEntryKind.income),
      );

      final result = await GetDefaultEntryKind(repository)();

      expect(
        result,
        const Right<Failure, DefaultEntryKind>(DefaultEntryKind.income),
      );
      verify(() => repository.getDefaultEntryKind()).called(1);
    });

    test('returns the repository failure unchanged', () async {
      const failure = UnexpectedFailure('unavailable');
      when(
        () => repository.getDefaultEntryKind(),
      ).thenAnswer((_) async => const Left<Failure, DefaultEntryKind>(failure));

      final result = await GetDefaultEntryKind(repository)();

      expect(result, const Left<Failure, DefaultEntryKind>(failure));
    });
  });
}
