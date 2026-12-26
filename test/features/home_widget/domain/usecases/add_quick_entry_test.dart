import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/home_widget/domain/usecases/add_quick_entry.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAddEntry extends Mock implements AddEntry {}

void main() {
  group(AddQuickEntry, () {
    final fixedNow = DateTime(2026, 12, 26, 9, 30);
    final entry = IncomeEntry(
      id: 'entry-1',
      amount: 1250,
      occurredAt: fixedNow,
      paymentMode: PaymentMode.cash,
      createdAt: fixedNow,
      updatedAt: fixedNow,
    );
    late _MockAddEntry addEntry;
    late AddQuickEntry useCase;

    setUp(() {
      addEntry = _MockAddEntry();
      useCase = AddQuickEntry(addEntry, clock: () => fixedNow);
    });

    test('saves the amount as a cash entry at the current time', () async {
      when(
        () => addEntry(
          amount: 1250,
          occurredAt: fixedNow,
          paymentMode: PaymentMode.cash,
        ),
      ).thenAnswer((_) async => Right<Failure, IncomeEntry>(entry));

      final result = await useCase(amount: 1250);

      expect(result, Right<Failure, IncomeEntry>(entry));
      verify(
        () => addEntry(
          amount: 1250,
          occurredAt: fixedNow,
          paymentMode: PaymentMode.cash,
        ),
      ).called(1);
    });

    test('passes validation failures through unchanged', () async {
      const failure = ValidationFailure('Amount must be greater than zero');
      when(
        () => addEntry(
          amount: 0,
          occurredAt: fixedNow,
          paymentMode: PaymentMode.cash,
        ),
      ).thenAnswer((_) async => const Left<Failure, IncomeEntry>(failure));

      final result = await useCase(amount: 0);

      expect(result, const Left<Failure, IncomeEntry>(failure));
    });
  });
}
