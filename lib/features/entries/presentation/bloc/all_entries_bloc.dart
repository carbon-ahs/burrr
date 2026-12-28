import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:burrr/features/entries/domain/entities/entry_filter.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/usecases/filter_entries.dart';
import 'package:burrr/features/entries/domain/usecases/get_all_entries.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_event.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_state.dart';

import '../../domain/usecases/watch_entry_changes.dart';

/// Loads every active payment and filters it for the "See all" page.
class AllEntriesBloc extends Bloc<AllEntriesEvent, AllEntriesState> {
  final WatchEntryChanges _watchEntryChanges;

  StreamSubscription<void>? _entryChangesSubscription;
  AllEntriesBloc({
    required GetAllEntries getAllEntries,
    required FilterEntries filterEntries,
    required WatchEntryChanges watchEntryChanges,
  }) : _getAllEntries = getAllEntries,
       _filterEntries = filterEntries,
       _watchEntryChanges = watchEntryChanges,
       super(const AllEntriesState()) {
    on<AllEntriesDataRequested>(_onDataRequested);
    on<AllEntriesKindFilterChanged>(_onKindFilterChanged);
    on<AllEntriesDateRangeFilterChanged>(_onDateRangeFilterChanged);
    on<AllEntriesSearchQueryChanged>(_onSearchQueryChanged);
    on<AllEntriesFiltersCleared>(_onFiltersCleared);

    _entryChangesSubscription = _watchEntryChanges().listen((_) {
      add(const AllEntriesDataRequested());
    });
  }

  final GetAllEntries _getAllEntries;
  final FilterEntries _filterEntries;

  List<MoneyEntry> _allEntries = const [];

  Future<void> _onDataRequested(
    AllEntriesDataRequested event,
    Emitter<AllEntriesState> emit,
  ) async {
    emit(state.copyWith(status: AllEntriesStatus.loading, failure: null));

    final result = await _getAllEntries();
    result.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(status: AllEntriesStatus.failure, failure: failure),
        );
      },
      (entries) {
        _allEntries = entries;
        emit(
          state.copyWith(
            status: AllEntriesStatus.success,
            entries: _filtered(entries, state.filter),
            failure: null,
          ),
        );
      },
    );
  }

  void _onKindFilterChanged(
    AllEntriesKindFilterChanged event,
    Emitter<AllEntriesState> emit,
  ) {
    _applyFilter(state.filter.withKind(event.kind), emit);
  }

  void _onDateRangeFilterChanged(
    AllEntriesDateRangeFilterChanged event,
    Emitter<AllEntriesState> emit,
  ) {
    _applyFilter(
      state.filter.withDateRange(
        startDate: event.startDate,
        endDate: event.endDate,
      ),
      emit,
    );
  }

  void _onSearchQueryChanged(
    AllEntriesSearchQueryChanged event,
    Emitter<AllEntriesState> emit,
  ) {
    _applyFilter(state.filter.withSearchQuery(event.query), emit);
  }

  void _onFiltersCleared(
    AllEntriesFiltersCleared event,
    Emitter<AllEntriesState> emit,
  ) {
    _applyFilter(const EntryFilter(), emit);
  }

  void _applyFilter(EntryFilter filter, Emitter<AllEntriesState> emit) {
    if (filter == state.filter) {
      return;
    }
    emit(
      state.copyWith(filter: filter, entries: _filtered(_allEntries, filter)),
    );
  }

  List<MoneyEntry> _filtered(List<MoneyEntry> entries, EntryFilter filter) {
    return _filterEntries(entries: entries, filter: filter);
  }

  @override
  Future<void> close() async {
    await _entryChangesSubscription?.cancel();
    await super.close();
  }
}
