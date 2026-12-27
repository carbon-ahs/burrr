import 'dart:async';

import 'package:burrr/core/error/exceptions.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/data/datasources/entry_local_data_source.dart';
import 'package:burrr/features/entries/data/repositories/entry_repository_impl.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryLocalDataSource extends Mock implements EntryLocalDataSource {}

void main() {
  group(EntryRepositoryImpl, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final entry = MoneyEntry(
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

    group('update', () {
      test('returns Right(unit) and calls the data source', () async {
        when(() => localDataSource.updateEntry(entry)).thenAnswer((_) async {});

        final result = await EntryRepositoryImpl(localDataSource).update(entry);

        expect(result, const Right<Failure, Unit>(unit));
        verify(() => localDataSource.updateEntry(entry)).called(1);
      });

      test('maps EntryNotFoundException to EntryNotFoundFailure', () async {
        when(
          () => localDataSource.updateEntry(entry),
        ).thenThrow(const EntryNotFoundException('missing'));

        final result = await EntryRepositoryImpl(localDataSource).update(entry);

        expect(
          result,
          const Left<Failure, Unit>(EntryNotFoundFailure('missing')),
        );
      });

      test('maps ValidationException to ValidationFailure', () async {
        final expense = MoneyEntry(
          id: 'expense-1',
          amount: 500,
          kind: EntryKind.expense,
          categoryId: 99,
          occurredAt: occurredAt,
          paymentMode: PaymentMode.cash,
          createdAt: occurredAt,
          updatedAt: occurredAt,
        );
        when(() => localDataSource.updateEntry(expense)).thenThrow(
          const ValidationException('Expense category is not available'),
        );

        final result = await EntryRepositoryImpl(
          localDataSource,
        ).update(expense);

        expect(
          result,
          const Left<Failure, Unit>(
            ValidationFailure('Expense category is not available'),
          ),
        );
      });

      test('maps DatabaseException to DatabaseFailure', () async {
        when(
          () => localDataSource.updateEntry(entry),
        ).thenThrow(const DatabaseException('disk full'));

        final result = await EntryRepositoryImpl(localDataSource).update(entry);

        expect(result, const Left<Failure, Unit>(DatabaseFailure('disk full')));
      });
    });

    group('delete', () {
      test('returns Right(unit) and forwards id and time', () async {
        final deletedAt = DateTime(2026, 12, 26);
        when(
          () =>
              localDataSource.deleteEntry(id: 'entry-1', deletedAt: deletedAt),
        ).thenAnswer((_) async {});

        final result = await EntryRepositoryImpl(
          localDataSource,
        ).delete(id: 'entry-1', deletedAt: deletedAt);

        expect(result, const Right<Failure, Unit>(unit));
        verify(
          () =>
              localDataSource.deleteEntry(id: 'entry-1', deletedAt: deletedAt),
        ).called(1);
      });

      test('maps EntryNotFoundException to EntryNotFoundFailure', () async {
        final deletedAt = DateTime(2026, 12, 26);
        when(
          () =>
              localDataSource.deleteEntry(id: 'missing', deletedAt: deletedAt),
        ).thenThrow(const EntryNotFoundException('missing'));

        final result = await EntryRepositoryImpl(
          localDataSource,
        ).delete(id: 'missing', deletedAt: deletedAt);

        expect(
          result,
          const Left<Failure, Unit>(EntryNotFoundFailure('missing')),
        );
      });

      test('maps DatabaseException to DatabaseFailure', () async {
        final deletedAt = DateTime(2026, 12, 26);
        when(
          () =>
              localDataSource.deleteEntry(id: 'entry-1', deletedAt: deletedAt),
        ).thenThrow(const DatabaseException('disk full'));

        final result = await EntryRepositoryImpl(
          localDataSource,
        ).delete(id: 'entry-1', deletedAt: deletedAt);

        expect(result, const Left<Failure, Unit>(DatabaseFailure('disk full')));
      });
    });

    group('getAll', () {
      test('returns the entries from the data source', () async {
        when(
          () => localDataSource.getAllEntries(),
        ).thenAnswer((_) async => [entry]);

        final result = await EntryRepositoryImpl(localDataSource).getAll();

        expect(result.isRight(), isTrue);
        expect(result.getOrElse(() => []), [entry]);
      });

      test('maps DatabaseException to DatabaseFailure', () async {
        when(
          () => localDataSource.getAllEntries(),
        ).thenThrow(const DatabaseException('disk full'));

        final result = await EntryRepositoryImpl(localDataSource).getAll();

        expect(
          result,
          const Left<Failure, List<MoneyEntry>>(DatabaseFailure('disk full')),
        );
      });
    });

    group('getRecent', () {
      test('requests the limit and returns the entries', () async {
        when(
          () => localDataSource.getRecentEntries(limit: 3),
        ).thenAnswer((_) async => [entry]);

        final result = await EntryRepositoryImpl(
          localDataSource,
        ).getRecent(limit: 3);

        expect(result.isRight(), isTrue);
        expect(result.getOrElse(() => []), [entry]);
        verify(() => localDataSource.getRecentEntries(limit: 3)).called(1);
      });

      test('maps exceptions to failures', () async {
        when(
          () => localDataSource.getRecentEntries(limit: 3),
        ).thenThrow(StateError('oops'));

        final result = await EntryRepositoryImpl(
          localDataSource,
        ).getRecent(limit: 3);

        expect(
          result,
          isA<Left<Failure, List<MoneyEntry>>>().having(
            (left) => left.value,
            'failure',
            isA<UnexpectedFailure>(),
          ),
        );
      });
    });

    group('getInRange', () {
      test('forwards the range and returns the entries', () async {
        final start = DateTime(2026, 12, 19);
        final end = DateTime(2026, 12, 26);
        when(
          () => localDataSource.getEntriesInRange(start: start, end: end),
        ).thenAnswer((_) async => [entry]);

        final result = await EntryRepositoryImpl(
          localDataSource,
        ).getInRange(start: start, end: end);

        expect(result.isRight(), isTrue);
        expect(result.getOrElse(() => []), [entry]);
        verify(
          () => localDataSource.getEntriesInRange(start: start, end: end),
        ).called(1);
      });

      test('maps DatabaseException to DatabaseFailure', () async {
        final start = DateTime(2026, 12, 19);
        final end = DateTime(2026, 12, 26);
        when(
          () => localDataSource.getEntriesInRange(start: start, end: end),
        ).thenThrow(const DatabaseException('disk full'));

        final result = await EntryRepositoryImpl(
          localDataSource,
        ).getInRange(start: start, end: end);

        expect(
          result,
          const Left<Failure, List<MoneyEntry>>(DatabaseFailure('disk full')),
        );
      });
    });

    group('watchChanges', () {
      test('supports multiple listeners', () async {
        when(() => localDataSource.insertEntry(entry)).thenAnswer((_) async {});
        final repository = EntryRepositoryImpl(localDataSource);
        var firstCount = 0;
        var secondCount = 0;
        final firstSubscription = repository.watchChanges().listen(
          (_) => firstCount++,
        );
        final secondSubscription = repository.watchChanges().listen(
          (_) => secondCount++,
        );
        addTearDown(() async {
          await firstSubscription.cancel();
          await secondSubscription.cancel();
        });

        await repository.add(entry);
        await Future<void>.delayed(Duration.zero);

        expect(firstCount, 1);
        expect(secondCount, 1);
      });

      test('emits one change per successful add, update, and delete', () async {
        when(() => localDataSource.insertEntry(entry)).thenAnswer((_) async {});
        when(() => localDataSource.updateEntry(entry)).thenAnswer((_) async {});
        final deletedAt = DateTime(2026, 12, 26);
        when(
          () =>
              localDataSource.deleteEntry(id: 'entry-1', deletedAt: deletedAt),
        ).thenAnswer((_) async {});
        final repository = EntryRepositoryImpl(localDataSource);
        var changes = 0;
        final subscription = repository.watchChanges().listen((_) => changes++);
        addTearDown(subscription.cancel);

        await repository.add(entry);
        await repository.update(entry);
        await repository.delete(id: 'entry-1', deletedAt: deletedAt);
        await Future<void>.delayed(Duration.zero);

        expect(changes, 3);
      });

      test('waits for the write to succeed before notifying', () async {
        final insertCompleter = Completer<void>();
        when(
          () => localDataSource.insertEntry(entry),
        ).thenAnswer((_) => insertCompleter.future);
        final repository = EntryRepositoryImpl(localDataSource);
        var changes = 0;
        final subscription = repository.watchChanges().listen((_) => changes++);
        addTearDown(subscription.cancel);

        final addFuture = repository.add(entry);
        await Future<void>.delayed(Duration.zero);
        expect(changes, 0);

        insertCompleter.complete();
        await addFuture;
        await Future<void>.delayed(Duration.zero);
        expect(changes, 1);
      });

      test('emits nothing when a write fails', () async {
        when(
          () => localDataSource.insertEntry(entry),
        ).thenThrow(const DatabaseException('disk full'));
        final repository = EntryRepositoryImpl(localDataSource);
        var changes = 0;
        final subscription = repository.watchChanges().listen((_) => changes++);
        addTearDown(subscription.cancel);

        final result = await repository.add(entry);
        await Future<void>.delayed(Duration.zero);

        expect(result, const Left<Failure, Unit>(DatabaseFailure('disk full')));
        expect(changes, 0);
      });
    });
  });
}
