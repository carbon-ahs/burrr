import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/app/router/app_routes.dart';
import 'package:burrr/app/widgets/app_logo.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/di/injection.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_summary.dart';
import 'package:burrr/features/dashboard/domain/entities/weekly_summary.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:burrr/features/dashboard/presentation/views/dashboard_view.dart';
import 'package:burrr/features/dashboard/presentation/widgets/weekly_income_chart.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/entries/domain/usecases/delete_entry.dart';
import 'package:burrr/features/entries/domain/usecases/update_entry.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class _MockDashboardBloc extends MockBloc<DashboardEvent, DashboardState>
    implements DashboardBloc {}

class _MockAddEntry extends Mock implements AddEntry {}

class _MockUpdateEntry extends Mock implements UpdateEntry {}

class _MockDeleteEntry extends Mock implements DeleteEntry {}

class _MockGetExpenseCategories extends Mock implements GetExpenseCategories {}

class _MockAddExpenseCategory extends Mock implements AddExpenseCategory {}

void main() {
  group(DashboardView, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final summary = WeeklySummary(
      days: [
        for (var day = 19; day <= 25; day++)
          DailySummary(
            date: DateTime(2026, 12, day),
            income: day == 25 ? 2500 : 0,
            expense: day == 25 ? 500 : 0,
          ),
      ],
      totalIncome: 2500,
      totalExpense: 500,
    );
    final incomeEntry = MoneyEntry(
      id: 'entry-1',
      amount: 2500,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.mobileBanking,
      note: 'consultation',
      createdAt: occurredAt,
      updatedAt: occurredAt,
    );
    final expenseEntry = MoneyEntry(
      id: 'entry-2',
      amount: 500,
      kind: EntryKind.expense,
      categoryId: 2,
      categoryName: 'Groceries',
      occurredAt: occurredAt.subtract(const Duration(hours: 1)),
      paymentMode: PaymentMode.card,
      note: 'weekly shop',
      createdAt: occurredAt,
      updatedAt: occurredAt,
    );
    final entries = [
      incomeEntry,
      expenseEntry,
      MoneyEntry(
        id: 'entry-3',
        amount: 100,
        occurredAt: occurredAt.subtract(const Duration(hours: 2)),
        paymentMode: PaymentMode.cash,
        createdAt: occurredAt,
        updatedAt: occurredAt,
      ),
    ];
    final categories = [
      ExpenseCategory(
        id: ExpenseCategory.othersId,
        name: AppStrings.othersCategoryName,
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      ),
      ExpenseCategory(
        id: 2,
        name: 'Groceries',
        createdAt: occurredAt,
        updatedAt: occurredAt,
      ),
    ];
    late _MockDashboardBloc bloc;
    late _MockAddEntry addEntry;
    late _MockUpdateEntry updateEntry;
    late _MockDeleteEntry deleteEntry;
    late _MockGetExpenseCategories getExpenseCategories;
    late _MockAddExpenseCategory addExpenseCategory;

    setUp(() {
      bloc = _MockDashboardBloc();
      addEntry = _MockAddEntry();
      updateEntry = _MockUpdateEntry();
      deleteEntry = _MockDeleteEntry();
      getExpenseCategories = _MockGetExpenseCategories();
      addExpenseCategory = _MockAddExpenseCategory();
      getIt
        ..registerSingleton<AddEntry>(addEntry)
        ..registerSingleton<UpdateEntry>(updateEntry)
        ..registerSingleton<DeleteEntry>(deleteEntry)
        ..registerSingleton<GetExpenseCategories>(getExpenseCategories)
        ..registerSingleton<AddExpenseCategory>(addExpenseCategory);
      when(() => getExpenseCategories()).thenAnswer(
        (_) async => Right<Failure, List<ExpenseCategory>>(categories),
      );
    });

    tearDown(() async {
      await getIt.reset();
    });

    Future<void> pumpView(
      WidgetTester tester,
      DashboardState state, {
      bool settle = true,
    }) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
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

    testWidgets('renders summary cards, two-series chart, and mixed entries', (
      tester,
    ) async {
      await pumpView(
        tester,
        DashboardState(
          status: DashboardStatus.success,
          summary: summary,
          recentEntries: entries,
        ),
      );

      expect(find.text(AppStrings.dashboardTitle), findsOneWidget);
      expect(find.byType(AppLogo), findsOneWidget);
      expect(find.text(AppStrings.summaryIncome), findsWidgets);
      expect(find.text(AppStrings.summaryExpenses), findsWidgets);
      expect(find.text(AppStrings.summaryNet), findsOneWidget);
      expect(find.text(MoneyFormatter.format(2500)), findsOneWidget);
      expect(find.text(MoneyFormatter.format(500)), findsOneWidget);
      expect(find.text(MoneyFormatter.formatNet(2000)), findsOneWidget);

      expect(find.text(AppStrings.lastSevenDaysSummary), findsOneWidget);
      expect(find.byType(WeeklyIncomeChart), findsOneWidget);
      expect(find.byType(SfCartesianChart), findsOneWidget);
      expect(find.byType(LineSeries<DailySummary, String>), findsNWidgets(2));

      expect(find.text(AppStrings.recentEntries), findsOneWidget);
      expect(find.text(AppStrings.seeAll), findsOneWidget);
      expect(find.text(MoneyFormatter.formatIncome(2500)), findsOneWidget);
      expect(find.text(MoneyFormatter.formatExpense(500)), findsOneWidget);
      expect(find.text(MoneyFormatter.formatIncome(100)), findsOneWidget);
      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('consultation'), findsOneWidget);
      expect(find.text('weekly shop'), findsOneWidget);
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

    testWidgets('shows an empty message when there are no entries', (
      tester,
    ) async {
      await pumpView(
        tester,
        DashboardState(status: DashboardStatus.success, summary: summary),
      );

      expect(find.text(AppStrings.noEntriesYet), findsOneWidget);
    });

    testWidgets('shows a refresh error banner while keeping data', (
      tester,
    ) async {
      await pumpView(
        tester,
        DashboardState(
          status: DashboardStatus.failure,
          summary: summary,
          recentEntries: entries,
          failure: const DatabaseFailure('disk full'),
        ),
      );

      expect(find.text(AppStrings.databaseFailure), findsOneWidget);
      expect(find.text(MoneyFormatter.format(2500)), findsOneWidget);

      await tester.tap(find.text(AppStrings.retry));
      verify(() => bloc.add(const DashboardDataRequested())).called(1);
    });

    testWidgets('tapping a recent entry opens the prefilled edit sheet', (
      tester,
    ) async {
      await pumpView(
        tester,
        DashboardState(
          status: DashboardStatus.success,
          summary: summary,
          recentEntries: entries,
        ),
      );

      await tester.tap(find.text(MoneyFormatter.formatExpense(500)));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.editEntryTitle), findsOneWidget);
      expect(find.byTooltip(AppStrings.updateEntry), findsOneWidget);
      expect(find.byTooltip(AppStrings.deleteEntry), findsOneWidget);
    });

    testWidgets('saving an edited entry reloads and shows Entry updated', (
      tester,
    ) async {
      when(
        () => updateEntry(
          original: expenseEntry,
          amount: 500,
          occurredAt: expenseEntry.occurredAt,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.card,
          note: 'weekly shop',
        ),
      ).thenAnswer((_) async => Right<Failure, MoneyEntry>(expenseEntry));
      await pumpView(
        tester,
        DashboardState(
          status: DashboardStatus.success,
          summary: summary,
          recentEntries: entries,
        ),
      );

      await tester.tap(find.text(MoneyFormatter.formatExpense(500)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(AppStrings.updateEntry));
      await tester.pumpAndSettle();

      verify(
        () => updateEntry(
          original: expenseEntry,
          amount: 500,
          occurredAt: expenseEntry.occurredAt,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.card,
          note: 'weekly shop',
        ),
      ).called(1);
      verify(() => bloc.add(const DashboardDataRequested())).called(1);
      expect(find.text(AppStrings.entryUpdated), findsOneWidget);
    });

    testWidgets('deleting an entry reloads and shows Entry deleted', (
      tester,
    ) async {
      when(
        () => deleteEntry(id: 'entry-2'),
      ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
      await pumpView(
        tester,
        DashboardState(
          status: DashboardStatus.success,
          summary: summary,
          recentEntries: entries,
        ),
      );

      await tester.tap(find.text(MoneyFormatter.formatExpense(500)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(AppStrings.deleteEntry));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.deleteEntryConfirmTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.delete));
      await tester.pumpAndSettle();

      verify(() => deleteEntry(id: 'entry-2')).called(1);
      verify(() => bloc.add(const DashboardDataRequested())).called(1);
      expect(find.text(AppStrings.entryDeleted), findsOneWidget);
    });

    testWidgets('dismissing the edit sheet does not reload', (tester) async {
      await pumpView(
        tester,
        DashboardState(
          status: DashboardStatus.success,
          summary: summary,
          recentEntries: entries,
        ),
      );

      await tester.tap(find.text(MoneyFormatter.formatExpense(500)));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.editEntryTitle), findsNothing);
      verifyNever(() => bloc.add(const DashboardDataRequested()));
      expect(find.text(AppStrings.entryUpdated), findsNothing);
      expect(find.text(AppStrings.entryDeleted), findsNothing);
    });

    testWidgets('navigates to all entries when See all is tapped', (
      tester,
    ) async {
      when(() => bloc.state).thenReturn(
        DashboardState(
          status: DashboardStatus.success,
          summary: summary,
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
                const Scaffold(body: Text('all-entries-page')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.seeAll));
      await tester.pumpAndSettle();

      expect(find.text('all-entries-page'), findsOneWidget);
    });
  });
}
