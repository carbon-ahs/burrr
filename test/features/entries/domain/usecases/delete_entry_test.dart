import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:burrr/features/entries/domain/usecases/delete_entry.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryRepository extends Mock implements EntryRepository {}

void main() {
  group(DeleteEntry, () {
    final fixedNow = DateTime(2026, 12, 26, 11);
    late _MockEntryRepository repository;

    setUp(() {
      repository = _MockEntryRepository();
    });

    test('soft-deletes the entry using the injected clock', () async {
      when(
        () => repository.delete(id: 'entry-1', deletedAt: fixedNow),
      ).thenAnswer((_) async => const Right(unit));

      final result = await DeleteEntry(repository, clock: () => fixedNow)(
        id: 'entry-1',
      );

      expect(result, const Right<Failure, Unit>(unit));
      verify(
        () => repository.delete(id: 'entry-1', deletedAt: fixedNow),
      ).called(1);
    });

    test('passes the repository failure through', () async {
      const failure = EntryNotFoundFailure('Entry does not exist');
      when(
        () => repository.delete(id: 'missing', deletedAt: fixedNow),
      ).thenAnswer((_) async => const Left<Failure, Unit>(failure));

      final result = await DeleteEntry(repository, clock: () => fixedNow)(
        id: 'missing',
      );

      expect(result, const Left<Failure, Unit>(failure));
    });
  });
}
