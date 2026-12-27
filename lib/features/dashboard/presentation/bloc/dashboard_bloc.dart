import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/dashboard/domain/entities/weekly_summary.dart';
import 'package:burrr/features/dashboard/domain/usecases/get_last_seven_days_summary.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:burrr/features/entries/domain/usecases/get_recent_entries.dart';

import '../../../entries/domain/usecases/watch_entry_changes.dart';

/// Loads the weekly income/expense summary and the latest entries.
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final WatchEntryChanges _watchEntryChanges;

  StreamSubscription<void>? _entryChangesSubscription;
  DashboardBloc({
    required GetLastSevenDaysSummary getLastSevenDaysSummary,
    required GetRecentEntries getRecentEntries,
    required WatchEntryChanges watchEntryChanges,
  }) : _getLastSevenDaysSummary = getLastSevenDaysSummary,
       _getRecentEntries = getRecentEntries,
       _watchEntryChanges = watchEntryChanges,
       super(const DashboardState()) {
    on<DashboardDataRequested>(_onDataRequested);
    _entryChangesSubscription = _watchEntryChanges().listen((_) {
      add(const DashboardDataRequested());
    });
  }

  static const int recentEntryLimit = 3;

  final GetLastSevenDaysSummary _getLastSevenDaysSummary;
  final GetRecentEntries _getRecentEntries;

  Future<void> _onDataRequested(
    DashboardDataRequested event,
    Emitter<DashboardState> emit,
  ) async {
    emit(state.copyWith(status: DashboardStatus.loading, failure: null));

    final summaryResult = await _getLastSevenDaysSummary();
    Failure? summaryFailure;
    final summary = summaryResult.fold<WeeklySummary?>((failure) {
      summaryFailure = failure;
      return null;
    }, (value) => value);
    if (summary == null) {
      addError(summaryFailure!);
      emit(
        state.copyWith(
          status: DashboardStatus.failure,
          failure: summaryFailure,
        ),
      );
      return;
    }

    final recentResult = await _getRecentEntries(limit: recentEntryLimit);

    recentResult.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(
            status: DashboardStatus.failure,
            summary: summary,
            failure: failure,
          ),
        );
      },
      (entries) {
        emit(
          state.copyWith(
            status: DashboardStatus.success,
            summary: summary,
            recentEntries: entries,
            failure: null,
          ),
        );
      },
    );
  }

  @override
  Future<void> close() async {
    await _entryChangesSubscription?.cancel();
    await super.close();
  }
}
