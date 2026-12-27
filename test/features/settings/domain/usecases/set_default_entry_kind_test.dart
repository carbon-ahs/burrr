import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:burrr/features/settings/domain/repositories/entry_defaults_repository.dart';
import 'package:burrr/features/settings/domain/usecases/set_default_entry_kind.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryDefaultsRepository extends Mock
    implements EntryDefaultsRepository {}

void main() {
  group(SetDefaultEntryKind, () {
    late _MockEntryDefaultsRepository repository;

    setUp(() {
      repository = _MockEntryDefaultsRepository();
    });

    test('forwards the default entry kind to the repository', () async {
      when(
        () => repository.setDefaultEntryKind(DefaultEntryKind.income),
      ).thenAnswer((_) async => const Right<Failure, Unit>(unit));

      final result = await SetDefaultEntryKind(repository)(
        DefaultEntryKind.income,
      );

      expect(result, const Right<Failure, Unit>(unit));
      verify(
        () => repository.setDefaultEntryKind(DefaultEntryKind.income),
      ).called(1);
    });

    test('returns the repository failure unchanged', () async {
      const failure = UnexpectedFailure('storage full');
      when(
        () => repository.setDefaultEntryKind(DefaultEntryKind.expense),
      ).thenAnswer((_) async => const Left<Failure, Unit>(failure));

      final result = await SetDefaultEntryKind(repository)(
        DefaultEntryKind.expense,
      );

      expect(result, const Left<Failure, Unit>(failure));
    });
  });
}
