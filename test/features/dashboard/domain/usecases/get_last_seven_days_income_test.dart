import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_income.dart';
import 'package:burrr/features/dashboard/domain/usecases/get_last_seven_days_income.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryRepository extends Mock implements EntryRepository {}

void main() {
  group(GetLastSevenDaysIncome, () {
    final fixedNow = DateTime(2026, 12, 25, 10, 30);
    late _MockEntryRepository repository;

    setUp(() {
      repository = _MockEntryRepository();
    });

    IncomeEntry buildEntry({
      required String id,
      required int amount,
      required DateTime occurredAt,
    }) {
      return IncomeEntry(
        id: id,
        amount: amount,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        createdAt: occurredAt,
        updatedAt: occurredAt,
      );
    }

    test('queries the seven local days and zero-fills missing days', () async {
      final start = DateTime(2026, 12, 19);
      final end = DateTime(2026, 12, 26);
      when(() => repository.getInRange(start: start, end: end)).thenAnswer(
        (_) async => Right<Failure, List<IncomeEntry>>([
          buildEntry(
            id: 'first',
            amount: 1000,
            occurredAt: DateTime(2026, 12, 19, 9),
          ),
          buildEntry(
            id: 'second',
            amount: 700,
            occurredAt: DateTime(2026, 12, 22, 11, 30),
          ),
          buildEntry(
            id: 'third',
            amount: 500,
            occurredAt: DateTime(2026, 12, 22, 16),
          ),
          buildEntry(
            id: 'today',
            amount: 2500,
            occurredAt: DateTime(2026, 12, 25, 8),
          ),
        ]),
      );

      final result = await GetLastSevenDaysIncome(
        repository,
        clock: () => fixedNow,
      )();

      expect(result.isRight(), isTrue);
      expect(result.getOrElse(() => []), [
        DailyIncome(date: DateTime(2026, 12, 19), amount: 1000),
        DailyIncome(date: DateTime(2026, 12, 20), amount: 0),
        DailyIncome(date: DateTime(2026, 12, 21), amount: 0),
        DailyIncome(date: DateTime(2026, 12, 22), amount: 1200),
        DailyIncome(date: DateTime(2026, 12, 23), amount: 0),
        DailyIncome(date: DateTime(2026, 12, 24), amount: 0),
        DailyIncome(date: DateTime(2026, 12, 25), amount: 2500),
      ]);
      verify(() => repository.getInRange(start: start, end: end)).called(1);
    });

    test('handles a week that crosses a month boundary', () async {
      final now = DateTime(2026, 1, 3, 12);
      final start = DateTime(2025, 12, 28);
      final end = DateTime(2026, 1, 4);
      when(() => repository.getInRange(start: start, end: end)).thenAnswer(
        (_) async => Right<Failure, List<IncomeEntry>>([
          buildEntry(
            id: 'entry',
            amount: 400,
            occurredAt: DateTime(2025, 12, 31, 15),
          ),
        ]),
      );

      final result = await GetLastSevenDaysIncome(
        repository,
        clock: () => now,
      )();

      expect(result.isRight(), isTrue);
      final days = result.getOrElse(() => []);
      expect(days, hasLength(7));
      expect(days.first.date, DateTime(2025, 12, 28));
      expect(days.last.date, DateTime(2026, 1, 3));
      expect(days[3], DailyIncome(date: DateTime(2025, 12, 31), amount: 400));
    });

    test('ignores entries outside the seven days', () async {
      final start = DateTime(2026, 12, 19);
      final end = DateTime(2026, 12, 26);
      when(() => repository.getInRange(start: start, end: end)).thenAnswer(
        (_) async => Right<Failure, List<IncomeEntry>>([
          buildEntry(
            id: 'outside',
            amount: 900,
            occurredAt: DateTime(2026, 12, 18, 23, 59),
          ),
        ]),
      );

      final result = await GetLastSevenDaysIncome(
        repository,
        clock: () => fixedNow,
      )();

      expect(result.isRight(), isTrue);
      expect(
        result.getOrElse(() => []).every((day) => day.amount == 0),
        isTrue,
      );
    });

    test('returns the repository failure unchanged', () async {
      const failure = DatabaseFailure('disk full');
      when(
        () => repository.getInRange(
          start: DateTime(2026, 12, 19),
          end: DateTime(2026, 12, 26),
        ),
      ).thenAnswer(
        (_) async => const Left<Failure, List<IncomeEntry>>(failure),
      );

      final result = await GetLastSevenDaysIncome(
        repository,
        clock: () => fixedNow,
      )();

      expect(result, const Left<Failure, List<DailyIncome>>(failure));
    });
  });
}
