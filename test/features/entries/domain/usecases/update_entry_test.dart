import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:burrr/features/entries/domain/usecases/update_entry.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryRepository extends Mock implements EntryRepository {}

void main() {
  group(UpdateEntry, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final createdAt = DateTime(2026, 12, 24, 8);
    final previousUpdatedAt = DateTime(2026, 12, 24, 9);
    final fixedNow = DateTime(2026, 12, 26, 11);
    late _MockEntryRepository repository;

    final incomeEntry = MoneyEntry(
      id: 'entry-1',
      amount: 1000,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.cash,
      note: 'consultation',
      createdAt: createdAt,
      updatedAt: previousUpdatedAt,
    );
    final expenseEntry = MoneyEntry(
      id: 'entry-2',
      amount: 500,
      kind: EntryKind.expense,
      categoryId: 2,
      categoryName: 'Groceries',
      occurredAt: occurredAt,
      paymentMode: PaymentMode.card,
      note: 'weekly',
      createdAt: createdAt,
      updatedAt: previousUpdatedAt,
    );

    UpdateEntry createUseCase() =>
        UpdateEntry(repository, clock: () => fixedNow);

    setUpAll(() {
      registerFallbackValue(incomeEntry);
    });

    setUp(() {
      repository = _MockEntryRepository();
    });

    test(
      'returns the original entry without calling update when unchanged',
      () async {
        final result = await createUseCase()(
          original: incomeEntry,
          amount: 1000,
          occurredAt: occurredAt,
          kind: EntryKind.income,
          paymentMode: PaymentMode.cash,
          note: 'consultation',
        );

        expect(result, Right<Failure, MoneyEntry>(incomeEntry));
        expect(
          result.getOrElse(() => incomeEntry).updatedAt,
          previousUpdatedAt,
        );
        verifyNever(() => repository.update(any()));
      },
    );

    test('treats blank and null notes as equivalent no-op', () async {
      final blankNoteEntry = MoneyEntry(
        id: 'entry-1',
        amount: 1000,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        note: '   ',
        createdAt: createdAt,
        updatedAt: previousUpdatedAt,
      );
      final result = await createUseCase()(
        original: blankNoteEntry,
        amount: 1000,
        occurredAt: occurredAt,
        kind: EntryKind.income,
        paymentMode: PaymentMode.cash,
      );

      expect(result, Right<Failure, MoneyEntry>(blankNoteEntry));
      verifyNever(() => repository.update(any()));
    });

    test('treats an income edit with a null note as unchanged', () async {
      final noNoteEntry = MoneyEntry(
        id: 'entry-1',
        amount: 1000,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        createdAt: createdAt,
        updatedAt: previousUpdatedAt,
      );

      final result = await createUseCase()(
        original: noNoteEntry,
        amount: 1000,
        occurredAt: occurredAt,
        kind: EntryKind.income,
        paymentMode: PaymentMode.cash,
      );

      expect(result, Right<Failure, MoneyEntry>(noNoteEntry));
      verifyNever(() => repository.update(any()));
    });

    test('compares occurredAt by epoch milliseconds', () async {
      final sameMillisecond = occurredAt.add(const Duration(microseconds: 500));
      final result = await createUseCase()(
        original: incomeEntry,
        amount: 1000,
        occurredAt: sameMillisecond,
        kind: EntryKind.income,
        paymentMode: PaymentMode.cash,
        note: 'consultation',
      );

      expect(result, Right<Failure, MoneyEntry>(incomeEntry));
      verifyNever(() => repository.update(any()));
    });

    test('updates the clock time and keeps id/createdAt on change', () async {
      when(
        () => repository.update(any()),
      ).thenAnswer((_) async => const Right(unit));

      final result = await createUseCase()(
        original: incomeEntry,
        amount: 1500,
        occurredAt: occurredAt,
        kind: EntryKind.income,
        paymentMode: PaymentMode.cash,
        note: '  consultation  ',
      );

      final expected = MoneyEntry(
        id: 'entry-1',
        amount: 1500,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        note: 'consultation',
        createdAt: createdAt,
        updatedAt: fixedNow,
      );
      expect(result, Right<Failure, MoneyEntry>(expected));
      verify(() => repository.update(expected)).called(1);
    });

    test('updates updatedAt when only occurredAt instant changes', () async {
      when(
        () => repository.update(any()),
      ).thenAnswer((_) async => const Right(unit));
      final newOccurredAt = occurredAt.add(const Duration(minutes: 1));

      final result = await createUseCase()(
        original: incomeEntry,
        amount: 1000,
        occurredAt: newOccurredAt,
        kind: EntryKind.income,
        paymentMode: PaymentMode.cash,
        note: 'consultation',
      );

      expect(result.getOrElse(() => incomeEntry).updatedAt, fixedNow);
      verify(
        () => repository.update(
          any(
            that: isA<MoneyEntry>()
                .having(
                  (entry) => entry.occurredAt,
                  'occurredAt',
                  newOccurredAt,
                )
                .having((entry) => entry.createdAt, 'createdAt', createdAt)
                .having((entry) => entry.updatedAt, 'updatedAt', fixedNow),
          ),
        ),
      ).called(1);
    });

    test('updates updatedAt when the payment mode changes', () async {
      when(
        () => repository.update(any()),
      ).thenAnswer((_) async => const Right(unit));

      final result = await createUseCase()(
        original: incomeEntry,
        amount: 1000,
        occurredAt: occurredAt,
        kind: EntryKind.income,
        paymentMode: PaymentMode.card,
        note: 'consultation',
      );

      expect(result.getOrElse(() => incomeEntry).paymentMode, PaymentMode.card);
      expect(result.getOrElse(() => incomeEntry).updatedAt, fixedNow);
    });

    test('updates updatedAt when the note changes', () async {
      when(
        () => repository.update(any()),
      ).thenAnswer((_) async => const Right(unit));

      final result = await createUseCase()(
        original: incomeEntry,
        amount: 1000,
        occurredAt: occurredAt,
        kind: EntryKind.income,
        paymentMode: PaymentMode.cash,
        note: 'follow-up',
      );

      expect(result.getOrElse(() => incomeEntry).note, 'follow-up');
      expect(result.getOrElse(() => incomeEntry).updatedAt, fixedNow);
    });

    test('normalizes a blank note to null on change', () async {
      when(
        () => repository.update(any()),
      ).thenAnswer((_) async => const Right(unit));

      final result = await createUseCase()(
        original: incomeEntry,
        amount: 1000,
        occurredAt: occurredAt,
        kind: EntryKind.income,
        paymentMode: PaymentMode.cash,
        note: '   ',
      );

      final updated = result.getOrElse(() => incomeEntry);
      expect(updated.note, isNull);
      expect(updated.updatedAt, fixedNow);
      verify(() => repository.update(updated)).called(1);
    });

    test('updates updatedAt when changing an expense category', () async {
      when(
        () => repository.update(any()),
      ).thenAnswer((_) async => const Right(unit));

      final result = await createUseCase()(
        original: expenseEntry,
        amount: 500,
        occurredAt: occurredAt,
        kind: EntryKind.expense,
        categoryId: 3,
        paymentMode: PaymentMode.card,
        note: 'weekly',
      );

      final updated = result.getOrElse(() => expenseEntry);
      expect(updated.categoryId, 3);
      expect(updated.updatedAt, fixedNow);
      verify(
        () => repository.update(
          any(
            that: isA<MoneyEntry>().having(
              (entry) => entry.categoryId,
              'categoryId',
              3,
            ),
          ),
        ),
      ).called(1);
    });

    test('changing income to expense requires and stores a category', () async {
      when(
        () => repository.update(any()),
      ).thenAnswer((_) async => const Right(unit));

      final result = await createUseCase()(
        original: incomeEntry,
        amount: 1000,
        occurredAt: occurredAt,
        kind: EntryKind.expense,
        categoryId: 1,
        paymentMode: PaymentMode.cash,
        note: 'consultation',
      );

      final updated = result.getOrElse(() => incomeEntry);
      expect(updated.kind, EntryKind.expense);
      expect(updated.categoryId, 1);
      expect(updated.updatedAt, fixedNow);
    });

    test('changing expense to income clears the category', () async {
      when(
        () => repository.update(any()),
      ).thenAnswer((_) async => const Right(unit));

      final result = await createUseCase()(
        original: expenseEntry,
        amount: 500,
        occurredAt: occurredAt,
        kind: EntryKind.income,
        paymentMode: PaymentMode.card,
        note: 'weekly',
      );

      final updated = result.getOrElse(() => expenseEntry);
      expect(updated.kind, EntryKind.income);
      expect(updated.categoryId, isNull);
      expect(updated.updatedAt, fixedNow);
    });

    test('rejects an income edit that carries a category id', () async {
      final result = await createUseCase()(
        original: incomeEntry,
        amount: 1000,
        occurredAt: occurredAt,
        kind: EntryKind.income,
        categoryId: 1,
        paymentMode: PaymentMode.cash,
        note: 'consultation',
      );

      expect(
        result,
        isA<Left<Failure, MoneyEntry>>().having(
          (left) => left.value,
          'failure',
          isA<ValidationFailure>(),
        ),
      );
      verifyNever(() => repository.update(any()));
    });

    test('rejects an expense edit without a category id', () async {
      final result = await createUseCase()(
        original: expenseEntry,
        amount: 500,
        occurredAt: occurredAt,
        kind: EntryKind.expense,
        paymentMode: PaymentMode.card,
        note: 'weekly',
      );

      expect(
        result,
        isA<Left<Failure, MoneyEntry>>().having(
          (left) => left.value,
          'failure',
          isA<ValidationFailure>(),
        ),
      );
      verifyNever(() => repository.update(any()));
    });

    test('rejects zero or negative amounts', () async {
      final result = await createUseCase()(
        original: incomeEntry,
        amount: 0,
        occurredAt: occurredAt,
        kind: EntryKind.income,
        paymentMode: PaymentMode.cash,
        note: 'consultation',
      );

      expect(
        result,
        isA<Left<Failure, MoneyEntry>>().having(
          (left) => left.value,
          'failure',
          isA<ValidationFailure>(),
        ),
      );
      verifyNever(() => repository.update(any()));
    });

    test('returns the repository failure unchanged', () async {
      const failure = EntryNotFoundFailure('Entry does not exist');
      when(
        () => repository.update(any()),
      ).thenAnswer((_) async => const Left<Failure, Unit>(failure));

      final result = await createUseCase()(
        original: incomeEntry,
        amount: 1500,
        occurredAt: occurredAt,
        kind: EntryKind.income,
        paymentMode: PaymentMode.cash,
        note: 'consultation',
      );

      expect(result, const Left<Failure, MoneyEntry>(failure));
    });
  });
}
