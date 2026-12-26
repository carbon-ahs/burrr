import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/app/router/app_routes.dart';
import 'package:burrr/app/widgets/app_logo.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_income.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:burrr/features/dashboard/presentation/views/dashboard_view.dart';
import 'package:burrr/features/dashboard/presentation/widgets/weekly_income_chart.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class _MockDashboardBloc extends MockBloc<DashboardEvent, DashboardState>
    implements DashboardBloc {}

void main() {
  group(DashboardView, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final dailyIncome = [
      for (var day = 19; day <= 25; day++)
        DailyIncome(
          date: DateTime(2026, 12, day),
          amount: day == 25 ? 2500 : 0,
        ),
    ];
    final entries = [
      IncomeEntry(
        id: 'entry-1',
        amount: 2500,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.mobileBanking,
        note: 'consultation',
        createdAt: occurredAt,
        updatedAt: occurredAt,
      ),
      IncomeEntry(
        id: 'entry-2',
        amount: 500,
        occurredAt: occurredAt.subtract(const Duration(hours: 1)),
        paymentMode: PaymentMode.card,
        createdAt: occurredAt,
        updatedAt: occurredAt,
      ),
      IncomeEntry(
        id: 'entry-3',
        amount: 100,
        occurredAt: occurredAt.subtract(const Duration(hours: 2)),
        paymentMode: PaymentMode.cash,
        createdAt: occurredAt,
        updatedAt: occurredAt,
      ),
    ];
    late _MockDashboardBloc bloc;

    setUp(() {
      bloc = _MockDashboardBloc();
    });

    Future<void> pumpView(
      WidgetTester tester,
      DashboardState state, {
      bool settle = true,
    }) async {
      when(() => bloc.state).thenReturn(state);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<DashboardBloc>.value(
            value: bloc,
            child: const DashboardView(),
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      }
    }

    testWidgets('renders the weekly line chart and recent payments', (
      tester,
    ) async {
      await pumpView(
        tester,
        DashboardState(
          status: DashboardStatus.success,
          dailyIncome: dailyIncome,
          recentEntries: entries,
        ),
      );

      expect(find.text(AppStrings.dashboardTitle), findsOneWidget);
      expect(find.byType(AppLogo), findsOneWidget);
      expect(find.text(AppStrings.lastSevenDaysIncome), findsOneWidget);
      expect(find.byType(WeeklyIncomeChart), findsOneWidget);
      expect(find.byType(SfCartesianChart), findsOneWidget);
      expect(find.byType(LineSeries<DailyIncome, String>), findsOneWidget);
      expect(find.text(AppStrings.recentPayments), findsOneWidget);
      expect(find.text(AppStrings.seeAll), findsOneWidget);
      for (final entry in entries) {
        expect(find.text(MoneyFormatter.format(entry.amount)), findsOneWidget);
      }
      expect(find.text('consultation'), findsOneWidget);
      expect(find.text(AppStrings.paymentModeMobileBanking), findsOneWidget);
      expect(find.text(AppStrings.paymentModeCard), findsOneWidget);
      expect(find.text(AppStrings.paymentModeCash), findsOneWidget);
    });

    testWidgets('shows a spinner while loading without data', (tester) async {
      await pumpView(
        tester,
        const DashboardState(status: DashboardStatus.loading),
        settle: false,
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows the failure message and retries', (tester) async {
      await pumpView(
        tester,
        const DashboardState(
          status: DashboardStatus.failure,
          failure: DatabaseFailure('disk full'),
        ),
      );

      expect(find.text(AppStrings.databaseFailure), findsOneWidget);

      await tester.tap(find.text(AppStrings.retry));
      verify(() => bloc.add(const DashboardDataRequested())).called(1);
    });

    testWidgets('shows an empty message when there are no payments', (
      tester,
    ) async {
      await pumpView(
        tester,
        DashboardState(
          status: DashboardStatus.success,
          dailyIncome: dailyIncome,
        ),
      );

      expect(find.text(AppStrings.noPaymentsYet), findsOneWidget);
    });

    testWidgets('does not render more than the recent payments in state', (
      tester,
    ) async {
      await pumpView(
        tester,
        DashboardState(
          status: DashboardStatus.success,
          dailyIncome: dailyIncome,
          recentEntries: entries,
        ),
      );

      expect(find.text(MoneyFormatter.format(2500)), findsOneWidget);
      expect(find.text(MoneyFormatter.format(500)), findsOneWidget);
      expect(find.text(MoneyFormatter.format(100)), findsOneWidget);
    });

    testWidgets('navigates to all payments when See all is tapped', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        DashboardState(
          status: DashboardStatus.success,
          dailyIncome: dailyIncome,
          recentEntries: entries,
        ),
      );
      final router = GoRouter(
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            builder: (context, state) => BlocProvider<DashboardBloc>.value(
              value: bloc,
              child: const DashboardView(),
            ),
          ),
          GoRoute(
            path: AppRoutes.entries,
            builder: (context, state) =>
                const Scaffold(body: Text('all-payments-page')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.seeAll));
      await tester.pumpAndSettle();

      expect(find.text('all-payments-page'), findsOneWidget);
    });
  });
}
