import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryRepository extends Mock implements EntryRepository {}

void main() {
  group(AddEntry, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final fixedNow = DateTime(2026, 12, 25, 10);
    late _MockEntryRepository repository;

    AddEntry createUseCase() {
      return AddEntry(
        repository,
        generateId: () => 'entry-1',
        clock: () => fixedNow,
      );
    }

    setUpAll(() {
      registerFallbackValue(
        MoneyEntry(
          id: 'fallback',
          amount: 0,
          occurredAt: occurredAt,
          paymentMode: PaymentMode.cash,
          createdAt: occurredAt,
          updatedAt: occurredAt,
        ),
      );
    });

    setUp(() {
      repository = _MockEntryRepository();
    });

    test(
      'creates an income entry with id, timestamps, and trimmed note',
      () async {
        final expected = MoneyEntry(
          id: 'entry-1',
          amount: 1000,
          occurredAt: occurredAt,
          paymentMode: PaymentMode.mobileBanking,
          note: 'consultation',
          createdAt: fixedNow,
          updatedAt: fixedNow,
        );
        when(
          () => repository.add(expected),
        ).thenAnswer((_) async => const Right(unit));

        final result = await createUseCase()(
          amount: 1000,
          occurredAt: occurredAt,
          paymentMode: PaymentMode.mobileBanking,
          note: '  consultation  ',
        );

        expect(result, Right<Failure, MoneyEntry>(expected));
        verify(() => repository.add(expected)).called(1);
      },
    );

    test('stores null when the note is blank', () async {
      final expected = MoneyEntry(
        id: 'entry-1',
        amount: 500,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        createdAt: fixedNow,
        updatedAt: fixedNow,
      );
      when(
        () => repository.add(expected),
      ).thenAnswer((_) async => const Right(unit));

      final result = await createUseCase()(
        amount: 500,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        note: '   ',
      );

      expect(result, Right<Failure, MoneyEntry>(expected));
    });

    test('creates an expense entry with its category id', () async {
      final expected = MoneyEntry(
        id: 'entry-1',
        amount: 500,
        kind: EntryKind.expense,
        categoryId: 2,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        createdAt: fixedNow,
        updatedAt: fixedNow,
      );
      when(
        () => repository.add(expected),
      ).thenAnswer((_) async => const Right(unit));

      final result = await createUseCase()(
        amount: 500,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        kind: EntryKind.expense,
        categoryId: 2,
      );

      expect(result, Right<Failure, MoneyEntry>(expected));
      verify(() => repository.add(expected)).called(1);
    });

    test('rejects an income entry that carries a category id', () async {
      final result = await createUseCase()(
        amount: 500,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        categoryId: 1,
      );

      expect(
        result,
        isA<Left<Failure, MoneyEntry>>().having(
          (left) => left.value,
          'failure',
          isA<ValidationFailure>(),
        ),
      );
      verifyNever(() => repository.add(any()));
    });

    test('rejects an expense entry without a category id', () async {
      final result = await createUseCase()(
        amount: 500,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        kind: EntryKind.expense,
      );

      expect(
        result,
        isA<Left<Failure, MoneyEntry>>().having(
          (left) => left.value,
          'failure',
          isA<ValidationFailure>(),
        ),
      );
      verifyNever(() => repository.add(any()));
    });

    test('returns ValidationFailure when amount is not positive', () async {
      final result = await createUseCase()(
        amount: 0,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
      );

      expect(
        result,
        isA<Left<Failure, MoneyEntry>>().having(
          (left) => left.value,
          'failure',
          isA<ValidationFailure>(),
        ),
      );
      verifyNever(() => repository.add(any()));
    });

    test('returns ValidationFailure when the note is too long', () async {
      final result = await createUseCase()(
        amount: 500,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        note: 'a' * (InputLimits.maxNoteLength + 1),
      );

      expect(
        result,
        isA<Left<Failure, MoneyEntry>>().having(
          (left) => left.value,
          'failure',
          isA<ValidationFailure>(),
        ),
      );
      verifyNever(() => repository.add(any()));
    });

    test('returns the repository failure unchanged', () async {
      const failure = DatabaseFailure('disk error');
      when(
        () => repository.add(any()),
      ).thenAnswer((_) async => const Left<Failure, Unit>(failure));

      final result = await createUseCase()(
        amount: 500,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
      );

      expect(result, const Left<Failure, MoneyEntry>(failure));
    });
  });
}
