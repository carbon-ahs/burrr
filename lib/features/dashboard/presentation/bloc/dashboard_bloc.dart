import 'package:bloc/bloc.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_income.dart';
import 'package:burrr/features/dashboard/domain/usecases/get_last_seven_days_income.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:burrr/features/entries/domain/usecases/get_recent_entries.dart';

/// Loads the weekly income chart and the latest payments for the dashboard.
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc({
    required GetLastSevenDaysIncome getLastSevenDaysIncome,
    required GetRecentEntries getRecentEntries,
  }) : _getLastSevenDaysIncome = getLastSevenDaysIncome,
       _getRecentEntries = getRecentEntries,
       super(const DashboardState()) {
    on<DashboardDataRequested>(_onDataRequested);
  }

  static const int recentPaymentLimit = 3;

  final GetLastSevenDaysIncome _getLastSevenDaysIncome;
  final GetRecentEntries _getRecentEntries;

  Future<void> _onDataRequested(
    DashboardDataRequested event,
    Emitter<DashboardState> emit,
  ) async {
    emit(state.copyWith(status: DashboardStatus.loading, failure: null));

    final incomeResult = await _getLastSevenDaysIncome();
    Failure? weeklyFailure;
    final weekly = incomeResult.fold<List<DailyIncome>?>((failure) {
      weeklyFailure = failure;
      return null;
    }, (days) => days);
    if (weekly == null) {
      addError(weeklyFailure!);
      emit(
        state.copyWith(status: DashboardStatus.failure, failure: weeklyFailure),
      );
      return;
    }

    final recentResult = await _getRecentEntries(limit: recentPaymentLimit);

    recentResult.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(
            status: DashboardStatus.failure,
            dailyIncome: weekly,
            failure: failure,
          ),
        );
      },
      (entries) {
        emit(
          state.copyWith(
            status: DashboardStatus.success,
            dailyIncome: weekly,
            recentEntries: entries,
            failure: null,
          ),
        );
      },
    );
  }
}
