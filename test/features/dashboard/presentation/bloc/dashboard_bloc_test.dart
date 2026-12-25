import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_income.dart';
import 'package:burrr/features/dashboard/domain/usecases/get_last_seven_days_income.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/get_recent_entries.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetLastSevenDaysIncome extends Mock
    implements GetLastSevenDaysIncome {}

class _MockGetRecentEntries extends Mock implements GetRecentEntries {}

void main() {
  group(DashboardBloc, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final dailyIncome = [
      DailyIncome(date: DateTime(2026, 12, 19), amount: 0),
      DailyIncome(date: DateTime(2026, 12, 25), amount: 2500),
    ];
    final entry = IncomeEntry(
      id: 'entry-1',
      amount: 2500,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.mobileBanking,
      note: 'consultation',
      createdAt: occurredAt,
      updatedAt: occurredAt,
    );
    late _MockGetLastSevenDaysIncome getLastSevenDaysIncome;
    late _MockGetRecentEntries getRecentEntries;

    setUp(() {
      getLastSevenDaysIncome = _MockGetLastSevenDaysIncome();
      getRecentEntries = _MockGetRecentEntries();
    });

    DashboardBloc buildBloc() {
      return DashboardBloc(
        getLastSevenDaysIncome: getLastSevenDaysIncome,
        getRecentEntries: getRecentEntries,
      );
    }

    group(DashboardDataRequested, () {
      blocTest<DashboardBloc, DashboardState>(
        'emits loading then success with weekly income and recent payments',
        setUp: () {
          when(() => getLastSevenDaysIncome()).thenAnswer(
            (_) async => Right<Failure, List<DailyIncome>>(dailyIncome),
          );
          when(
            () => getRecentEntries(limit: 3),
          ).thenAnswer((_) async => Right<Failure, List<IncomeEntry>>([entry]));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const DashboardDataRequested()),
        expect: () => [
          const DashboardState(status: DashboardStatus.loading),
          DashboardState(
            status: DashboardStatus.success,
            dailyIncome: dailyIncome,
            recentEntries: [entry],
          ),
        ],
        verify: (_) {
          verify(() => getLastSevenDaysIncome()).called(1);
          verify(() => getRecentEntries(limit: 3)).called(1);
        },
      );

      blocTest<DashboardBloc, DashboardState>(
        'emits loading then failure when weekly income fails',
        setUp: () {
          const failure = DatabaseFailure('disk full');
          when(() => getLastSevenDaysIncome()).thenAnswer(
            (_) async => const Left<Failure, List<DailyIncome>>(failure),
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
        'keeps weekly income and fails when recent payments fail',
        setUp: () {
          const failure = DatabaseFailure('disk full');
          when(() => getLastSevenDaysIncome()).thenAnswer(
            (_) async => Right<Failure, List<DailyIncome>>(dailyIncome),
          );
          when(() => getRecentEntries(limit: 3)).thenAnswer(
            (_) async => const Left<Failure, List<IncomeEntry>>(failure),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const DashboardDataRequested()),
        expect: () => [
          const DashboardState(status: DashboardStatus.loading),
          DashboardState(
            status: DashboardStatus.failure,
            dailyIncome: dailyIncome,
            failure: const DatabaseFailure('disk full'),
          ),
        ],
        errors: () => [isA<DatabaseFailure>()],
      );

      blocTest<DashboardBloc, DashboardState>(
        'keeps existing data visible while refreshing',
        seed: () => DashboardState(
          status: DashboardStatus.success,
          dailyIncome: dailyIncome,
          recentEntries: [entry],
        ),
        setUp: () {
          when(() => getLastSevenDaysIncome()).thenAnswer(
            (_) async => Right<Failure, List<DailyIncome>>(dailyIncome),
          );
          when(
            () => getRecentEntries(limit: 3),
          ).thenAnswer((_) async => Right<Failure, List<IncomeEntry>>([entry]));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const DashboardDataRequested()),
        expect: () => [
          DashboardState(
            status: DashboardStatus.loading,
            dailyIncome: dailyIncome,
            recentEntries: [entry],
          ),
          DashboardState(
            status: DashboardStatus.success,
            dailyIncome: dailyIncome,
            recentEntries: [entry],
          ),
        ],
      );
    });
  });
}
