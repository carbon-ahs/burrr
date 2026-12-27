import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_summary.dart';
import 'package:burrr/features/dashboard/domain/entities/weekly_summary.dart';
import 'package:burrr/features/dashboard/domain/usecases/get_last_seven_days_summary.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/get_recent_entries.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetLastSevenDaysSummary extends Mock
    implements GetLastSevenDaysSummary {}

class _MockGetRecentEntries extends Mock implements GetRecentEntries {}

void main() {
  group(DashboardBloc, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final summary = WeeklySummary(
      days: [
        DailySummary(date: DateTime(2026, 12, 19), income: 0, expense: 0),
        DailySummary(date: DateTime(2026, 12, 25), income: 2500, expense: 500),
      ],
      totalIncome: 2500,
      totalExpense: 500,
    );
    final entry = MoneyEntry(
      id: 'entry-1',
      amount: 2500,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.mobileBanking,
      note: 'consultation',
      createdAt: occurredAt,
      updatedAt: occurredAt,
    );
    final expense = MoneyEntry(
      id: 'expense-1',
      amount: 500,
      kind: EntryKind.expense,
      categoryId: 2,
      categoryName: 'Groceries',
      occurredAt: occurredAt,
      paymentMode: PaymentMode.cash,
      createdAt: occurredAt,
      updatedAt: occurredAt,
    );
    late _MockGetLastSevenDaysSummary getLastSevenDaysSummary;
    late _MockGetRecentEntries getRecentEntries;

    setUp(() {
      getLastSevenDaysSummary = _MockGetLastSevenDaysSummary();
      getRecentEntries = _MockGetRecentEntries();
    });

    DashboardBloc buildBloc() {
      return DashboardBloc(
        getLastSevenDaysSummary: getLastSevenDaysSummary,
        getRecentEntries: getRecentEntries,
      );
    }

    group(DashboardDataRequested, () {
      blocTest<DashboardBloc, DashboardState>(
        'emits loading then success with summary and recent entries',
        setUp: () {
          when(
            () => getLastSevenDaysSummary(),
          ).thenAnswer((_) async => Right<Failure, WeeklySummary>(summary));
          when(() => getRecentEntries(limit: 3)).thenAnswer(
            (_) async => Right<Failure, List<MoneyEntry>>([entry, expense]),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const DashboardDataRequested()),
        expect: () => [
          const DashboardState(status: DashboardStatus.loading),
          DashboardState(
            status: DashboardStatus.success,
            summary: summary,
            recentEntries: [entry, expense],
          ),
        ],
        verify: (_) {
          verify(() => getLastSevenDaysSummary()).called(1);
          verify(() => getRecentEntries(limit: 3)).called(1);
        },
      );

      blocTest<DashboardBloc, DashboardState>(
        'emits loading then failure when the summary fails',
        setUp: () {
          const failure = DatabaseFailure('disk full');
          when(() => getLastSevenDaysSummary()).thenAnswer(
            (_) async => const Left<Failure, WeeklySummary>(failure),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const DashboardDataRequested()),
        expect: () => [
          const DashboardState(status: DashboardStatus.loading),
          const DashboardState(
            status: DashboardStatus.failure,
            failure: DatabaseFailure('disk full'),
          ),
        ],
        errors: () => [isA<DatabaseFailure>()],
        verify: (_) {
          verifyNever(() => getRecentEntries(limit: any(named: 'limit')));
        },
      );

      blocTest<DashboardBloc, DashboardState>(
        'keeps the summary and fails when recent entries fail',
        setUp: () {
          const failure = DatabaseFailure('disk full');
          when(
            () => getLastSevenDaysSummary(),
          ).thenAnswer((_) async => Right<Failure, WeeklySummary>(summary));
          when(() => getRecentEntries(limit: 3)).thenAnswer(
            (_) async => const Left<Failure, List<MoneyEntry>>(failure),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const DashboardDataRequested()),
        expect: () => [
          const DashboardState(status: DashboardStatus.loading),
          DashboardState(
            status: DashboardStatus.failure,
            summary: summary,
            failure: const DatabaseFailure('disk full'),
          ),
        ],
        errors: () => [isA<DatabaseFailure>()],
      );

      blocTest<DashboardBloc, DashboardState>(
        'keeps existing data visible while refreshing',
        seed: () => DashboardState(
          status: DashboardStatus.success,
          summary: summary,
          recentEntries: [entry],
        ),
        setUp: () {
          when(
            () => getLastSevenDaysSummary(),
          ).thenAnswer((_) async => Right<Failure, WeeklySummary>(summary));
          when(() => getRecentEntries(limit: 3)).thenAnswer(
            (_) async => Right<Failure, List<MoneyEntry>>([entry, expense]),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const DashboardDataRequested()),
        expect: () => [
          DashboardState(
            status: DashboardStatus.loading,
            summary: summary,
            recentEntries: [entry],
          ),
          DashboardState(
            status: DashboardStatus.success,
            summary: summary,
            recentEntries: [entry, expense],
          ),
        ],
      );
    });
  });
}
