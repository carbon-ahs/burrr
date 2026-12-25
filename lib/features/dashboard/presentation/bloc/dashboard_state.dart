import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_income.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:equatable/equatable.dart';

enum DashboardStatus { initial, loading, success, failure }

/// State of the dashboard: weekly chart points and the latest payments.
class DashboardState extends Equatable {
  const DashboardState({
    this.status = DashboardStatus.initial,
    this.dailyIncome = const [],
    this.recentEntries = const [],
    this.failure,
  });

  final DashboardStatus status;
  final List<DailyIncome> dailyIncome;
  final List<IncomeEntry> recentEntries;
  final Failure? failure;

  bool get hasData => dailyIncome.isNotEmpty;

  static const Object _unset = Object();

  DashboardState copyWith({
    DashboardStatus? status,
    List<DailyIncome>? dailyIncome,
    List<IncomeEntry>? recentEntries,
    Object? failure = _unset,
  }) {
    return DashboardState(
      status: status ?? this.status,
      dailyIncome: dailyIncome ?? this.dailyIncome,
      recentEntries: recentEntries ?? this.recentEntries,
      failure: identical(failure, _unset) ? this.failure : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [status, dailyIncome, recentEntries, failure];
}
