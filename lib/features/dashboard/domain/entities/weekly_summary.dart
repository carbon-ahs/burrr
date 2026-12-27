import 'package:burrr/features/dashboard/domain/entities/daily_summary.dart';
import 'package:equatable/equatable.dart';

/// Seven-day daily rows with period totals for the dashboard.
class WeeklySummary extends Equatable {
  const WeeklySummary({
    required this.days,
    required this.totalIncome,
    required this.totalExpense,
  });

  final List<DailySummary> days;
  final int totalIncome;
  final int totalExpense;

  /// Income minus expenses across the whole window; can be negative.
  int get totalNet => totalIncome - totalExpense;

  @override
  List<Object> get props => [days, totalIncome, totalExpense];
}
