import 'package:burrr/core/error/exceptions.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/data/datasources/entry_local_data_source.dart';
import 'package:burrr/features/entries/data/repositories/entry_repository_impl.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryLocalDataSource extends Mock implements EntryLocalDataSource {}

void main() {
  group(EntryRepositoryImpl, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final entry = IncomeEntry(
      id: 'entry-1',
      amount: 1000,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.cash,
      createdAt: occurredAt,
      updatedAt: occurredAt,
    );
    late _MockEntryLocalDataSource localDataSource;

    setUp(() {
      localDataSource = _MockEntryLocalDataSource();
    });

    test('returns Right(unit) and inserts the entry on success', () async {
      when(() => localDataSource.insertEntry(entry)).thenAnswer((_) async {});

      final result = await EntryRepositoryImpl(localDataSource).add(entry);

      expect(result, const Right<Failure, Unit>(unit));
      verify(() => localDataSource.insertEntry(entry)).called(1);
    });

    test('maps DatabaseException to DatabaseFailure', () async {
      when(
        () => localDataSource.insertEntry(entry),
      ).thenThrow(const DatabaseException('disk full'));

      final result = await EntryRepositoryImpl(localDataSource).add(entry);

      expect(result, const Left<Failure, Unit>(DatabaseFailure('disk full')));
    });

    test('maps unexpected errors to UnexpectedFailure', () async {
      when(
        () => localDataSource.insertEntry(entry),
      ).thenThrow(StateError('oops'));

      final result = await EntryRepositoryImpl(localDataSource).add(entry);

      expect(
        result,
        isA<Left<Failure, Unit>>().having(
          (left) => left.value,
          'failure',
          isA<UnexpectedFailure>(),
        ),
      );
    });
  });
}
