import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/get_all_entries.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_event.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetAllEntries extends Mock implements GetAllEntries {}

void main() {
  group(AllEntriesBloc, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final entry = IncomeEntry(
      id: 'entry-1',
      amount: 1000,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.cash,
      createdAt: occurredAt,
      updatedAt: occurredAt,
    );
    late _MockGetAllEntries getAllEntries;

    setUp(() {
      getAllEntries = _MockGetAllEntries();
    });

    AllEntriesBloc buildBloc() => AllEntriesBloc(getAllEntries: getAllEntries);

    group(AllEntriesDataRequested, () {
      blocTest<AllEntriesBloc, AllEntriesState>(
        'emits loading then success with the entries',
        setUp: () {
          when(
            () => getAllEntries(),
          ).thenAnswer((_) async => Right<Failure, List<IncomeEntry>>([entry]));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const AllEntriesDataRequested()),
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: [entry]),
        ],
        verify: (_) {
          verify(() => getAllEntries()).called(1);
        },
      );

      blocTest<AllEntriesBloc, AllEntriesState>(
        'emits loading then failure when the use case fails',
        setUp: () {
          const failure = DatabaseFailure('disk full');
          when(() => getAllEntries()).thenAnswer(
            (_) async => const Left<Failure, List<IncomeEntry>>(failure),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const AllEntriesDataRequested()),
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          const AllEntriesState(
            status: AllEntriesStatus.failure,
            failure: DatabaseFailure('disk full'),
          ),
        ],
        errors: () => [isA<DatabaseFailure>()],
      );
    });
  });
}
