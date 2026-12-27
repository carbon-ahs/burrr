import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_summary.dart';
import 'package:burrr/features/dashboard/domain/entities/weekly_summary.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';

/// Builds a seven-day income/expense/net summary ending on the current local day.
class GetLastSevenDaysSummary {
  GetLastSevenDaysSummary(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const int dayCount = 7;

  final EntryRepository _repository;
  final DateTime Function() _clock;

  Future<Either<Failure, WeeklySummary>> call() async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(today.year, today.month, today.day - (dayCount - 1));
    final end = DateTime(today.year, today.month, today.day + 1);

    final result = await _repository.getInRange(start: start, end: end);
    return result.map((entries) => _summarize(entries, start));
  }

  WeeklySummary _summarize(List<MoneyEntry> entries, DateTime start) {
    final incomeByDay = <DateTime, int>{};
    final expenseByDay = <DateTime, int>{};
    for (var offset = 0; offset < dayCount; offset++) {
      final day = DateTime(start.year, start.month, start.day + offset);
      incomeByDay[day] = 0;
      expenseByDay[day] = 0;
    }

    for (final entry in entries) {
      final occurredAt = entry.occurredAt;
      final day = DateTime(occurredAt.year, occurredAt.month, occurredAt.day);
      final income = incomeByDay[day];
      final expense = expenseByDay[day];
      if (income == null || expense == null) {
        continue;
      }
      if (entry.kind == EntryKind.income) {
        incomeByDay[day] = income + entry.amount;
      } else {
        expenseByDay[day] = expense + entry.amount;
      }
    }

    final days = <DailySummary>[
      for (final day in incomeByDay.keys)
        DailySummary(
          date: day,
          income: incomeByDay[day]!,
          expense: expenseByDay[day]!,
        ),
    ];
    var totalIncome = 0;
    var totalExpense = 0;
    for (final day in days) {
      totalIncome += day.income;
      totalExpense += day.expense;
    }
    return WeeklySummary(
      days: days,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
    );
  }
}
