import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_summary.dart';
import 'package:burrr/features/dashboard/domain/entities/weekly_summary.dart';
import 'package:burrr/features/dashboard/domain/usecases/get_last_seven_days_summary.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryRepository extends Mock implements EntryRepository {}

void main() {
  group(GetLastSevenDaysSummary, () {
    final fixedNow = DateTime(2026, 12, 25, 10, 30);
    late _MockEntryRepository repository;

    setUp(() {
      repository = _MockEntryRepository();
    });

    MoneyEntry buildEntry({
      required String id,
      required int amount,
      required DateTime occurredAt,
      EntryKind kind = EntryKind.income,
    }) {
      return MoneyEntry(
        id: id,
        amount: amount,
        kind: kind,
        categoryId: kind == EntryKind.expense ? 2 : null,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        createdAt: occurredAt,
        updatedAt: occurredAt,
      );
    }

    test(
      'queries seven local days and zero-fills income, expense, and net',
      () async {
        final start = DateTime(2026, 12, 19);
        final end = DateTime(2026, 12, 26);
        when(() => repository.getInRange(start: start, end: end)).thenAnswer(
          (_) async => Right<Failure, List<MoneyEntry>>([
            buildEntry(
              id: 'income-1',
              amount: 1000,
              occurredAt: DateTime(2026, 12, 19, 9),
            ),
            buildEntry(
              id: 'income-2',
              amount: 700,
              occurredAt: DateTime(2026, 12, 22, 11, 30),
            ),
            buildEntry(
              id: 'expense-1',
              amount: 500,
              occurredAt: DateTime(2026, 12, 22, 16),
              kind: EntryKind.expense,
            ),
            buildEntry(
              id: 'income-3',
              amount: 2500,
              occurredAt: DateTime(2026, 12, 25, 8),
            ),
          ]),
        );

        final result = await GetLastSevenDaysSummary(
          repository,
          clock: () => fixedNow,
        )();

        expect(result.isRight(), isTrue);
        final summary = result.getOrElse(
          () => const WeeklySummary(days: [], totalIncome: 0, totalExpense: 0),
        );
        expect(summary.days, [
          DailySummary(date: DateTime(2026, 12, 19), income: 1000, expense: 0),
          DailySummary(date: DateTime(2026, 12, 20), income: 0, expense: 0),
          DailySummary(date: DateTime(2026, 12, 21), income: 0, expense: 0),
          DailySummary(date: DateTime(2026, 12, 22), income: 700, expense: 500),
          DailySummary(date: DateTime(2026, 12, 23), income: 0, expense: 0),
          DailySummary(date: DateTime(2026, 12, 24), income: 0, expense: 0),
          DailySummary(date: DateTime(2026, 12, 25), income: 2500, expense: 0),
        ]);
        expect(summary.days[3].net, 200);
        expect(summary.totalIncome, 4200);
        expect(summary.totalExpense, 500);
        expect(summary.totalNet, 3700);
        verify(() => repository.getInRange(start: start, end: end)).called(1);
      },
    );

    test('supports expenses only and negative net totals', () async {
      final start = DateTime(2026, 12, 19);
      final end = DateTime(2026, 12, 26);
      when(() => repository.getInRange(start: start, end: end)).thenAnswer(
        (_) async => Right<Failure, List<MoneyEntry>>([
          buildEntry(
            id: 'expense-1',
            amount: 1500,
            occurredAt: DateTime(2026, 12, 25, 8),
            kind: EntryKind.expense,
          ),
        ]),
      );

      final result = await GetLastSevenDaysSummary(
        repository,
        clock: () => fixedNow,
      )();

      final summary = result.getOrElse(
        () => const WeeklySummary(days: [], totalIncome: 0, totalExpense: 0),
      );
      expect(summary.totalIncome, 0);
      expect(summary.totalExpense, 1500);
      expect(summary.totalNet, -1500);
      expect(summary.days.last.expense, 1500);
      expect(summary.days.last.net, -1500);
    });

    test('handles a week that crosses a month boundary', () async {
      final now = DateTime(2026, 1, 3, 12);
      final start = DateTime(2025, 12, 28);
      final end = DateTime(2026, 1, 4);
      when(() => repository.getInRange(start: start, end: end)).thenAnswer(
        (_) async => Right<Failure, List<MoneyEntry>>([
          buildEntry(
            id: 'entry',
            amount: 400,
            occurredAt: DateTime(2025, 12, 31, 15),
          ),
        ]),
      );

      final result = await GetLastSevenDaysSummary(
        repository,
        clock: () => now,
      )();

      expect(result.isRight(), isTrue);
      final days = result
          .getOrElse(
            () =>
                const WeeklySummary(days: [], totalIncome: 0, totalExpense: 0),
          )
          .days;
      expect(days, hasLength(7));
      expect(days.first.date, DateTime(2025, 12, 28));
      expect(days.last.date, DateTime(2026, 1, 3));
      expect(
        days[3],
        DailySummary(date: DateTime(2025, 12, 31), income: 400, expense: 0),
      );
    });

    test('ignores entries outside the seven days', () async {
      final start = DateTime(2026, 12, 19);
      final end = DateTime(2026, 12, 26);
      when(() => repository.getInRange(start: start, end: end)).thenAnswer(
        (_) async => Right<Failure, List<MoneyEntry>>([
          buildEntry(
            id: 'outside',
            amount: 900,
            occurredAt: DateTime(2026, 12, 18, 23, 59),
          ),
        ]),
      );

      final result = await GetLastSevenDaysSummary(
        repository,
        clock: () => fixedNow,
      )();

      final summary = result.getOrElse(
        () => const WeeklySummary(days: [], totalIncome: 0, totalExpense: 0),
      );
      expect(summary.totalIncome, 0);
      expect(summary.totalExpense, 0);
      expect(summary.days.every((day) => day.income == 0), isTrue);
      expect(summary.days.every((day) => day.expense == 0), isTrue);
    });

    test('returns the repository failure unchanged', () async {
      const failure = DatabaseFailure('disk full');
      when(
        () => repository.getInRange(
          start: DateTime(2026, 12, 19),
          end: DateTime(2026, 12, 26),
        ),
      ).thenAnswer((_) async => const Left<Failure, List<MoneyEntry>>(failure));

      final result = await GetLastSevenDaysSummary(
        repository,
        clock: () => fixedNow,
      )();

      expect(result, const Left<Failure, WeeklySummary>(failure));
    });
  });
}
