import 'package:equatable/equatable.dart';

/// Income and expense totals for one local calendar day.
class DailySummary extends Equatable {
  const DailySummary({
    required this.date,
    required this.income,
    required this.expense,
  });

  /// Local midnight of the day.
  final DateTime date;

  /// Whole Bangladeshi Taka received that day.
  final int income;

  /// Whole Bangladeshi Taka spent that day.
  final int expense;

  /// Income minus expense; can be negative.
  int get net => income - expense;

  @override
  List<Object> get props => [date, income, expense];
}
