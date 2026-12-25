import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_income.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';

/// Builds a seven-point daily income series ending on the current local day.
class GetLastSevenDaysIncome {
  GetLastSevenDaysIncome(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const int dayCount = 7;

  final EntryRepository _repository;
  final DateTime Function() _clock;

  Future<Either<Failure, List<DailyIncome>>> call() async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(today.year, today.month, today.day - (dayCount - 1));
    final end = DateTime(today.year, today.month, today.day + 1);

    final result = await _repository.getInRange(start: start, end: end);
    return result.map((entries) => _dailyTotals(entries, start));
  }

  List<DailyIncome> _dailyTotals(List<IncomeEntry> entries, DateTime start) {
    final totals = <DateTime, int>{};
    for (var offset = 0; offset < dayCount; offset++) {
      totals[DateTime(start.year, start.month, start.day + offset)] = 0;
    }

    for (final entry in entries) {
      final occurredAt = entry.occurredAt;
      final day = DateTime(occurredAt.year, occurredAt.month, occurredAt.day);
      final current = totals[day];
      if (current != null) {
        totals[day] = current + entry.amount;
      }
    }

    return [
      for (final day in totals.entries)
        DailyIncome(date: day.key, amount: day.value),
    ];
  }
}
