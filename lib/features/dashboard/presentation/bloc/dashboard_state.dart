import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/dashboard/domain/entities/weekly_summary.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:equatable/equatable.dart';

enum DashboardStatus { initial, loading, success, failure }

/// State of the dashboard: weekly summary and the latest entries.
class DashboardState extends Equatable {
  const DashboardState({
    this.status = DashboardStatus.initial,
    this.summary = const WeeklySummary(
      days: [],
      totalIncome: 0,
      totalExpense: 0,
    ),
    this.recentEntries = const [],
    this.failure,
  });

  final DashboardStatus status;
  final WeeklySummary summary;
  final List<MoneyEntry> recentEntries;
  final Failure? failure;

  bool get hasData => summary.days.isNotEmpty;

  static const Object _unset = Object();

  DashboardState copyWith({
    DashboardStatus? status,
    WeeklySummary? summary,
    List<MoneyEntry>? recentEntries,
    Object? failure = _unset,
  }) {
    return DashboardState(
      status: status ?? this.status,
      summary: summary ?? this.summary,
      recentEntries: recentEntries ?? this.recentEntries,
      failure: identical(failure, _unset) ? this.failure : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [status, summary, recentEntries, failure];
}
