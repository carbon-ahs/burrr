import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:burrr/features/entries/domain/usecases/get_recent_entries.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryRepository extends Mock implements EntryRepository {}

void main() {
  group(GetRecentEntries, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final entry = IncomeEntry(
      id: 'entry-1',
      amount: 1000,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.cash,
      createdAt: occurredAt,
      updatedAt: occurredAt,
    );
    late _MockEntryRepository repository;

    setUp(() {
      repository = _MockEntryRepository();
    });

    test('requests the given limit and returns the entries', () async {
      when(
        () => repository.getRecent(limit: 3),
      ).thenAnswer((_) async => Right<Failure, List<IncomeEntry>>([entry]));

      final result = await GetRecentEntries(repository)(limit: 3);

      expect(result.isRight(), isTrue);
      expect(result.getOrElse(() => []), [entry]);
      verify(() => repository.getRecent(limit: 3)).called(1);
    });

    test(
      'returns an empty list without querying for a non-positive limit',
      () async {
        final result = await GetRecentEntries(repository)(limit: 0);

        expect(result.isRight(), isTrue);
        expect(result.getOrElse(() => [entry]), isEmpty);
        verifyNever(() => repository.getRecent(limit: any(named: 'limit')));
      },
    );

    test('returns the repository failure unchanged', () async {
      const failure = DatabaseFailure('disk full');
      when(() => repository.getRecent(limit: 3)).thenAnswer(
        (_) async => const Left<Failure, List<IncomeEntry>>(failure),
      );

      final result = await GetRecentEntries(repository)(limit: 3);

      expect(result, const Left<Failure, List<IncomeEntry>>(failure));
    });
  });
}
