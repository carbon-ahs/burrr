import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/entry_filter.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/entry_sort_order.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/filter_entries.dart';
import 'package:burrr/features/entries/domain/usecases/get_all_entries.dart';
import 'package:burrr/features/entries/domain/usecases/sort_entries.dart';
import 'package:burrr/features/entries/domain/usecases/watch_entry_changes.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_event.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetAllEntries extends Mock implements GetAllEntries {}

class _MockWatchEntryChanges extends Mock implements WatchEntryChanges {}

void main() {
  group(AllEntriesBloc, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final incomeEntry = MoneyEntry(
      id: 'entry-1',
      amount: 1000,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.cash,
      createdAt: occurredAt,
      updatedAt: occurredAt,
    );
    final expenseEntry = MoneyEntry(
      id: 'entry-2',
      amount: 500,
      kind: EntryKind.expense,
      occurredAt: occurredAt.subtract(const Duration(days: 1)),
      paymentMode: PaymentMode.card,
      createdAt: occurredAt,
      updatedAt: occurredAt,
    );
    final entries = [incomeEntry, expenseEntry];
    late _MockGetAllEntries getAllEntries;
    late _MockWatchEntryChanges watchEntryChanges;
    late StreamController<void> changesController;

    setUp(() {
      getAllEntries = _MockGetAllEntries();
      when(
        () => getAllEntries(),
      ).thenAnswer((_) async => Right<Failure, List<MoneyEntry>>(entries));
      watchEntryChanges = _MockWatchEntryChanges();
      changesController = StreamController<void>.broadcast();
      when(
        () => watchEntryChanges(),
      ).thenAnswer((_) => changesController.stream);
    });

    tearDown(() async {
      await changesController.close();
    });

    AllEntriesBloc buildBloc() => AllEntriesBloc(
      getAllEntries: getAllEntries,
      filterEntries: const FilterEntries(),
      sortEntries: const SortEntries(),
      watchEntryChanges: watchEntryChanges,
    );

    group(AllEntriesDataRequested, () {
      blocTest<AllEntriesBloc, AllEntriesState>(
        'emits loading then success with the entries',
        setUp: () {
          when(() => getAllEntries()).thenAnswer(
            (_) async => Right<Failure, List<MoneyEntry>>([incomeEntry]),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const AllEntriesDataRequested()),
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [incomeEntry],
          ),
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
            (_) async => const Left<Failure, List<MoneyEntry>>(failure),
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

    group(AllEntriesKindFilterChanged, () {
      blocTest<AllEntriesBloc, AllEntriesState>(
        'filters the loaded entries by expense kind',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const AllEntriesDataRequested());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesKindFilterChanged(EntryKind.expense));
        },
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(kind: EntryKind.expense),
          ),
        ],
        verify: (_) {
          verify(() => getAllEntries()).called(1);
        },
      );

      blocTest<AllEntriesBloc, AllEntriesState>(
        'restores every entry when kind returns to all',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const AllEntriesDataRequested());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesKindFilterChanged(EntryKind.expense));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesKindFilterChanged(null));
        },
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(kind: EntryKind.expense),
          ),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
        ],
      );
    });

    group(AllEntriesDateRangeFilterChanged, () {
      blocTest<AllEntriesBloc, AllEntriesState>(
        'filters the loaded entries to the selected local dates',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const AllEntriesDataRequested());
          await Future<void>.delayed(Duration.zero);
          bloc.add(
            AllEntriesDateRangeFilterChanged(
              startDate: DateTime(2026, 12, 24),
              endDate: DateTime(2026, 12, 24),
            ),
          );
        },
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: EntryFilter(
              startDate: DateTime(2026, 12, 24),
              endDate: DateTime(2026, 12, 24),
            ),
          ),
        ],
      );
    });

    group(AllEntriesSearchQueryChanged, () {
      blocTest<AllEntriesBloc, AllEntriesState>(
        'filters the loaded entries by amount text',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const AllEntriesDataRequested());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesSearchQueryChanged('50'));
        },
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(searchQuery: '50'),
          ),
        ],
        verify: (_) {
          verify(() => getAllEntries()).called(1);
        },
      );

      blocTest<AllEntriesBloc, AllEntriesState>(
        'combines the amount search with active filters',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const AllEntriesDataRequested());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesKindFilterChanged(EntryKind.expense));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesSearchQueryChanged('50'));
        },
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(kind: EntryKind.expense),
          ),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(
              kind: EntryKind.expense,
              searchQuery: '50',
            ),
          ),
        ],
      );

      blocTest<AllEntriesBloc, AllEntriesState>(
        'restores every entry when the search query is cleared',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const AllEntriesDataRequested());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesSearchQueryChanged('50'));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesSearchQueryChanged(''));
        },
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(searchQuery: '50'),
          ),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
        ],
      );
    });

    group(AllEntriesFiltersReset, () {
      blocTest<AllEntriesBloc, AllEntriesState>(
        'resets both kind and date range filters',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const AllEntriesDataRequested());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesKindFilterChanged(EntryKind.expense));
          await Future<void>.delayed(Duration.zero);
          bloc.add(
            AllEntriesDateRangeFilterChanged(
              startDate: DateTime(2026, 12, 24),
              endDate: DateTime(2026, 12, 24),
            ),
          );
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesFiltersReset());
        },
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(kind: EntryKind.expense),
          ),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: EntryFilter(
              kind: EntryKind.expense,
              startDate: DateTime(2026, 12, 24),
              endDate: DateTime(2026, 12, 24),
            ),
          ),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
        ],
      );

      blocTest<AllEntriesBloc, AllEntriesState>(
        'keeps the amount search query when resetting filters',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const AllEntriesDataRequested());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesSearchQueryChanged('50'));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesKindFilterChanged(EntryKind.expense));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesFiltersReset());
        },
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(searchQuery: '50'),
          ),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(
              kind: EntryKind.expense,
              searchQuery: '50',
            ),
          ),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(searchQuery: '50'),
          ),
        ],
      );
    });

    group(AllEntriesSortOrderToggled, () {
      blocTest<AllEntriesBloc, AllEntriesState>(
        'toggles entries between newest first and oldest first',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const AllEntriesDataRequested());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesSortOrderToggled());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesSortOrderToggled());
        },
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry, incomeEntry],
            sortOrder: EntrySortOrder.oldestFirst,
          ),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
        ],
      );

      blocTest<AllEntriesBloc, AllEntriesState>(
        'keeps active filters and sort order when reloading',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const AllEntriesDataRequested());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesSearchQueryChanged('0'));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesSortOrderToggled());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesDataRequested());
        },
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: entries,
            filter: const EntryFilter(searchQuery: '0'),
          ),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry, incomeEntry],
            filter: const EntryFilter(searchQuery: '0'),
            sortOrder: EntrySortOrder.oldestFirst,
          ),
          AllEntriesState(
            status: AllEntriesStatus.loading,
            entries: [expenseEntry, incomeEntry],
            filter: const EntryFilter(searchQuery: '0'),
            sortOrder: EntrySortOrder.oldestFirst,
          ),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry, incomeEntry],
            filter: const EntryFilter(searchQuery: '0'),
            sortOrder: EntrySortOrder.oldestFirst,
          ),
        ],
        verify: (_) {
          verify(() => getAllEntries()).called(2);
        },
      );
    });

    blocTest<AllEntriesBloc, AllEntriesState>(
      'keeps the active filter after reloading entries',
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const AllEntriesDataRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const AllEntriesKindFilterChanged(EntryKind.expense));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const AllEntriesDataRequested());
      },
      expect: () => [
        const AllEntriesState(status: AllEntriesStatus.loading),
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
        AllEntriesState(
          status: AllEntriesStatus.success,
          entries: [expenseEntry],
          filter: const EntryFilter(kind: EntryKind.expense),
        ),
        AllEntriesState(
          status: AllEntriesStatus.loading,
          entries: [expenseEntry],
          filter: const EntryFilter(kind: EntryKind.expense),
        ),
        AllEntriesState(
          status: AllEntriesStatus.success,
          entries: [expenseEntry],
          filter: const EntryFilter(kind: EntryKind.expense),
        ),
      ],
      verify: (_) {
        verify(() => getAllEntries()).called(2);
      },
    );

    group('entry changes', () {
      blocTest<AllEntriesBloc, AllEntriesState>(
        'reloads and keeps the active filter when the repository reports a change',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const AllEntriesDataRequested());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const AllEntriesKindFilterChanged(EntryKind.expense));
          await Future<void>.delayed(Duration.zero);
          changesController.add(null);
          await Future<void>.delayed(Duration.zero);
        },
        expect: () => [
          const AllEntriesState(status: AllEntriesStatus.loading),
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(kind: EntryKind.expense),
          ),
          AllEntriesState(
            status: AllEntriesStatus.loading,
            entries: [expenseEntry],
            filter: const EntryFilter(kind: EntryKind.expense),
          ),
          AllEntriesState(
            status: AllEntriesStatus.success,
            entries: [expenseEntry],
            filter: const EntryFilter(kind: EntryKind.expense),
          ),
        ],
        verify: (_) {
          verify(() => getAllEntries()).called(2);
        },
      );

      blocTest<AllEntriesBloc, AllEntriesState>(
        'cancels its change subscription when closed',
        build: buildBloc,
        act: (_) {
          expect(changesController.hasListener, isTrue);
        },
        verify: (_) {
          expect(changesController.hasListener, isFalse);
        },
      );
    });
  });
}
