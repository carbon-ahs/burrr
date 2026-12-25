import 'package:equatable/equatable.dart';

/// Total income received on one local calendar day.
class DailyIncome extends Equatable {
  const DailyIncome({required this.date, required this.amount});

  /// Local midnight of the day.
  final DateTime date;

  /// Whole Bangladeshi Taka received that day.
  final int amount;

  @override
  List<Object> get props => [date, amount];
}
