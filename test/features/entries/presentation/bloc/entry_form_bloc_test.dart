import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_event.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAddEntry extends Mock implements AddEntry {}

void main() {
  group(EntryFormBloc, () {
    final fixedNow = DateTime(2026, 12, 25, 9, 30);
    final newOccurredAt = DateTime(2026, 12, 24, 8);
    final savedEntry = IncomeEntry(
      id: 'entry-1',
      amount: 1000,
      occurredAt: fixedNow,
      paymentMode: PaymentMode.cash,
      createdAt: fixedNow,
      updatedAt: fixedNow,
    );
    late _MockAddEntry addEntry;

    EntryFormBloc buildBloc() {
      return EntryFormBloc(addEntry: addEntry, clock: () => fixedNow);
    }

    setUp(() {
      addEntry = _MockAddEntry();
    });

    test('starts with an empty cash entry at the current time', () {
      final bloc = buildBloc();
      addTearDown(bloc.close);

      expect(bloc.state, EntryFormState(occurredAt: fixedNow));
    });

    group('EntryFormDigitPressed', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'appends pressed digits to the amount',
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const EntryFormDigitPressed(1))
            ..add(const EntryFormDigitPressed(0))
            ..add(const EntryFormDigitPressed(0))
            ..add(const EntryFormDigitPressed(0));
        },
        expect: () => [
          EntryFormState(occurredAt: fixedNow, amount: 1),
          EntryFormState(occurredAt: fixedNow, amount: 10),
          EntryFormState(occurredAt: fixedNow, amount: 100),
          EntryFormState(occurredAt: fixedNow, amount: 1000),
        ],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'caps the amount at the maximum allowed value',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 111111111),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormDigitPressed(9)),
        expect: () => [
          EntryFormState(occurredAt: fixedNow, amount: InputLimits.maxAmount),
        ],
      );
    });

    group('EntryFormDoubleZeroPressed', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'appends two zeros to the amount',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 5),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormDoubleZeroPressed()),
        expect: () => [EntryFormState(occurredAt: fixedNow, amount: 500)],
      );
    });

    group('EntryFormBackspacePressed', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'removes the last digit',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 123),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormBackspacePressed()),
        expect: () => [EntryFormState(occurredAt: fixedNow, amount: 12)],
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'turns a single digit into zero',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 5),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormBackspacePressed()),
        expect: () => [EntryFormState(occurredAt: fixedNow)],
      );
    });

    group('EntryFormClearPressed', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'resets the amount to zero',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 1000),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormClearPressed()),
        expect: () => [EntryFormState(occurredAt: fixedNow)],
      );
    });

    group('EntryFormQuickAmountAdded', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'adds the chip amount to the current amount',
        seed: () => EntryFormState(occurredAt: fixedNow, amount: 1000),
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormQuickAmountAdded(500)),
        expect: () => [EntryFormState(occurredAt: fixedNow, amount: 1500)],
      );
    });

    group('EntryFormOccurredAtChanged', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'updates the occurred time',
        build: buildBloc,
        act: (bloc) => bloc.add(EntryFormOccurredAtChanged(newOccurredAt)),
        expect: () => [EntryFormState(occurredAt: newOccurredAt)],
      );
    });

    group('EntryFormPaymentModeChanged', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'updates the payment mode',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const EntryFormPaymentModeChanged(PaymentMode.card)),
        expect: () => [
          EntryFormState(occurredAt: fixedNow, paymentMode: PaymentMode.card),
        ],
      );
    });

    group('EntryFormNoteChanged', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'updates the note',
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormNoteChanged('consultation')),
        expect: () => [
          EntryFormState(occurredAt: fixedNow, note: 'consultation'),
        ],
      );
    });

    group('EntryFormSubmitted', () {
      blocTest<EntryFormBloc, EntryFormState>(
        'shows an error and does not save when the amount is zero',
        build: buildBloc,
        act: (bloc) => bloc.add(const EntryFormSubmitted()),
        expect: () => [
          EntryFormState(occurredAt: fixedNow, showAmountError: true),
        ],
        verify: (_) {
          verifyNever(
            () => addEntry(
              amount: 0,
              occurredAt: fixedNow,
              paymentMode: PaymentMode.cash,
              note: '',
            ),
          );
        },
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'emits submitting then success when the entry is saved',
        setUp: () {
          when(
            () => addEntry(
              amount: 1000,
              occurredAt: fixedNow,
              paymentMode: PaymentMode.cash,
              note: '',
            ),
          ).thenAnswer((_) async => Right<Failure, IncomeEntry>(savedEntry));
        },
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const EntryFormDigitPressed(1))
            ..add(const EntryFormDigitPressed(0))
            ..add(const EntryFormDigitPressed(0))
            ..add(const EntryFormDigitPressed(0))
            ..add(const EntryFormSubmitted());
        },
        expect: () => [
          EntryFormState(occurredAt: fixedNow, amount: 1),
          EntryFormState(occurredAt: fixedNow, amount: 10),
          EntryFormState(occurredAt: fixedNow, amount: 100),
          EntryFormState(occurredAt: fixedNow, amount: 1000),
          EntryFormState(
            occurredAt: fixedNow,
            amount: 1000,
            status: EntryFormStatus.submitting,
          ),
          EntryFormState(
            occurredAt: fixedNow,
            amount: 1000,
            status: EntryFormStatus.success,
          ),
        ],
        verify: (_) {
          verify(
            () => addEntry(
              amount: 1000,
              occurredAt: fixedNow,
              paymentMode: PaymentMode.cash,
              note: '',
            ),
          ).called(1);
        },
      );

      blocTest<EntryFormBloc, EntryFormState>(
        'emits submitting then failure when the use case fails',
        setUp: () {
          const failure = DatabaseFailure('disk full');
          when(
            () => addEntry(
              amount: 1000,
              occurredAt: fixedNow,
              paymentMode: PaymentMode.cash,
              note: '',
            ),
          ).thenAnswer((_) async => const Left<Failure, IncomeEntry>(failure));
        },
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const EntryFormDigitPressed(1))
            ..add(const EntryFormDigitPressed(0))
            ..add(const EntryFormDigitPressed(0))
            ..add(const EntryFormDigitPressed(0))
            ..add(const EntryFormSubmitted());
        },
        expect: () => [
          EntryFormState(occurredAt: fixedNow, amount: 1),
          EntryFormState(occurredAt: fixedNow, amount: 10),
          EntryFormState(occurredAt: fixedNow, amount: 100),
          EntryFormState(occurredAt: fixedNow, amount: 1000),
          EntryFormState(
            occurredAt: fixedNow,
            amount: 1000,
            status: EntryFormStatus.submitting,
          ),
          EntryFormState(
            occurredAt: fixedNow,
            amount: 1000,
            status: EntryFormStatus.failure,
            failure: const DatabaseFailure('disk full'),
          ),
        ],
        errors: () => [isA<DatabaseFailure>()],
      );
    });

    blocTest<EntryFormBloc, EntryFormState>(
      'clears the previous error when the user edits again',
      seed: () => EntryFormState(
        occurredAt: fixedNow,
        status: EntryFormStatus.failure,
        failure: const DatabaseFailure('disk full'),
        showAmountError: true,
      ),
      build: buildBloc,
      act: (bloc) => bloc.add(const EntryFormDigitPressed(5)),
      expect: () => [EntryFormState(occurredAt: fixedNow, amount: 5)],
    );
  });
}
