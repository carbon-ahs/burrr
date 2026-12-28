import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/app/widgets/rotating_logo.dart';
import 'package:burrr/core/constants/app_assets.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/di/injection.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/utils/date_time_formatter.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/features/entries/domain/entities/entry_filter.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/entry_sort_order.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/entries/domain/usecases/delete_entry.dart';
import 'package:burrr/features/entries/domain/usecases/update_entry.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_event.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_state.dart';
import 'package:burrr/features/entries/presentation/views/all_entries_view.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAllEntriesBloc extends MockBloc<AllEntriesEvent, AllEntriesState>
    implements AllEntriesBloc {}

class _MockAddEntry extends Mock implements AddEntry {}

class _MockUpdateEntry extends Mock implements UpdateEntry {}

class _MockDeleteEntry extends Mock implements DeleteEntry {}

class _MockGetExpenseCategories extends Mock implements GetExpenseCategories {}

class _MockAddExpenseCategory extends Mock implements AddExpenseCategory {}

void main() {
  group(AllEntriesView, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final createdAt = DateTime(2026, 12, 20, 8);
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
      paymentMode: PaymentMode.cash,
      note: 'weekly shop',
      createdAt: occurredAt,
      updatedAt: occurredAt,
    );
    final entries = [incomeEntry, expenseEntry];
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
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
    ];
    late _MockAllEntriesBloc bloc;
    late _MockAddEntry addEntry;
    late _MockUpdateEntry updateEntry;
    late _MockDeleteEntry deleteEntry;
    late _MockGetExpenseCategories getExpenseCategories;
    late _MockAddExpenseCategory addExpenseCategory;

    setUp(() {
      bloc = _MockAllEntriesBloc();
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
      AllEntriesState state, {
      bool settle = true,
    }) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      when(() => bloc.state).thenReturn(state);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AllEntriesBloc>.value(
            value: bloc,
            child: const AllEntriesView(),
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      }
    }

    testWidgets('renders every entry with signed amounts and dates', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );

      expect(find.text(AppStrings.allEntriesTitle), findsOneWidget);
      expect(find.text(MoneyFormatter.formatIncome(2500)), findsOneWidget);
      expect(find.text(MoneyFormatter.formatExpense(500)), findsOneWidget);
      expect(
        find.text(DateTimeFormatter.shortDateTime(entries[0].occurredAt)),
        findsOneWidget,
      );
      expect(
        find.text(DateTimeFormatter.shortDateTime(entries[1].occurredAt)),
        findsOneWidget,
      );
    });

    testWidgets('shows the rotating logo loader while loading', (tester) async {
      await pumpView(
        tester,
        const AllEntriesState(status: AllEntriesStatus.loading),
        settle: false,
      );

      expect(find.byType(RotatingLogo), findsOneWidget);
    });

    testWidgets('shows an empty message when there are no entries', (
      tester,
    ) async {
      await pumpView(
        tester,
        const AllEntriesState(status: AllEntriesStatus.success),
      );

      expect(find.text(AppStrings.noEntriesYet), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    Future<void> openFilters(WidgetTester tester) async {
      await tester.tap(find.byTooltip(AppStrings.filterEntriesTooltip));
      await tester.pump();
    }

    testWidgets(
      'renders search controls and reveals the filter chips from the filter button',
      (tester) async {
        await pumpView(
          tester,
          AllEntriesState(status: AllEntriesStatus.success, entries: entries),
        );

        expect(find.text(AppStrings.searchAmountHint), findsOneWidget);
        expect(find.byTooltip(AppStrings.searchEntriesTooltip), findsOneWidget);
        expect(find.byTooltip(AppStrings.filterEntriesTooltip), findsOneWidget);
        expect(
          find.byTooltip(AppStrings.sortNewestFirstTooltip),
          findsOneWidget,
        );
        expect(find.byType(ChoiceChip), findsNothing);
        expect(find.byType(FilterChip), findsNothing);

        await openFilters(tester);

        expect(find.byType(ChoiceChip), findsNWidgets(3));
        expect(
          find.widgetWithText(ChoiceChip, AppStrings.allKindsFilter),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(ChoiceChip, AppStrings.incomeLabel),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(ChoiceChip, AppStrings.expenseLabel),
          findsOneWidget,
        );
        expect(find.byType(FilterChip), findsOneWidget);
        expect(find.text(AppStrings.dateRangeFilter), findsOneWidget);

        final allChip = tester.widget<ChoiceChip>(
          find.widgetWithText(ChoiceChip, AppStrings.allKindsFilter),
        );
        expect(allChip.selected, isTrue);

        await tester.tap(find.byTooltip(AppStrings.filterEntriesTooltip));
        await tester.pump();
        expect(find.byType(ChoiceChip), findsNothing);
      },
    );

    testWidgets('typing dispatches the amount search immediately', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );
      final field = find.byType(TextField);

      await tester.enterText(field, '5');
      verify(() => bloc.add(const AllEntriesSearchQueryChanged('5'))).called(1);

      await tester.enterText(field, '50');
      verify(
        () => bloc.add(const AllEntriesSearchQueryChanged('50')),
      ).called(1);

      await tester.enterText(field, '');
      verify(() => bloc.add(const AllEntriesSearchQueryChanged(''))).called(1);
    });

    testWidgets('search icon dispatches the current amount query', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );

      await tester.enterText(find.byType(TextField), '500');
      clearInteractions(bloc);
      await tester.tap(find.byTooltip(AppStrings.searchEntriesTooltip));
      await tester.pump();

      verify(
        () => bloc.add(const AllEntriesSearchQueryChanged('500')),
      ).called(1);
    });

    testWidgets('keyboard search action dispatches the current amount query', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );

      await tester.enterText(find.byType(TextField), '50');
      clearInteractions(bloc);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();

      verify(
        () => bloc.add(const AllEntriesSearchQueryChanged('50')),
      ).called(1);
    });

    testWidgets('keeps only digits in the amount search field', (tester) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );

      await tester.enterText(find.byType(TextField), '5a0b0');

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, '500');
    });

    testWidgets('prefills the search field from the active filter', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(
          status: AllEntriesStatus.success,
          entries: [expenseEntry],
          filter: const EntryFilter(searchQuery: '50'),
        ),
      );

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, '50');
    });

    testWidgets('tapping kind chips dispatches the kind filter events', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );
      await openFilters(tester);

      await tester.tap(find.text(AppStrings.incomeLabel));
      await tester.pump();
      verify(
        () => bloc.add(const AllEntriesKindFilterChanged(EntryKind.income)),
      ).called(1);

      await tester.tap(find.text(AppStrings.expenseLabel));
      await tester.pump();
      verify(
        () => bloc.add(const AllEntriesKindFilterChanged(EntryKind.expense)),
      ).called(1);
    });

    testWidgets('tapping All dispatches the all-kinds filter', (tester) async {
      await pumpView(
        tester,
        const AllEntriesState(
          status: AllEntriesStatus.success,
          filter: EntryFilter(kind: EntryKind.income),
        ),
      );
      await openFilters(tester);

      await tester.tap(find.text(AppStrings.allKindsFilter));
      await tester.pump();
      verify(() => bloc.add(const AllEntriesKindFilterChanged(null))).called(1);
    });

    testWidgets('shows the active filter selections when chips are open', (
      tester,
    ) async {
      final filter = EntryFilter(
        kind: EntryKind.expense,
        startDate: DateTime(2026, 12, 24),
        endDate: DateTime(2026, 12, 26),
      );
      await pumpView(
        tester,
        AllEntriesState(
          status: AllEntriesStatus.success,
          entries: [expenseEntry],
          filter: filter,
        ),
      );

      await openFilters(tester);

      expect(
        find.text(
          DateTimeFormatter.dateRange(
            DateTime(2026, 12, 24),
            DateTime(2026, 12, 26),
          ),
        ),
        findsOneWidget,
      );
      final expenseChip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, AppStrings.expenseLabel),
      );
      expect(expenseChip.selected, isTrue);
      final dateChip = tester.widget<FilterChip>(find.byType(FilterChip));
      expect(dateChip.selected, isTrue);
    });

    testWidgets('tapping the filter icon resets filters and toggles chips', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(
          status: AllEntriesStatus.success,
          entries: entries,
          filter: const EntryFilter(kind: EntryKind.expense),
        ),
      );

      await tester.tap(find.byTooltip(AppStrings.filterEntriesTooltip));
      await tester.pump();
      verify(() => bloc.add(const AllEntriesFiltersReset())).called(1);
      expect(find.byType(ChoiceChip), findsNWidgets(3));

      clearInteractions(bloc);
      await tester.tap(find.byTooltip(AppStrings.filterEntriesTooltip));
      await tester.pump();
      verify(() => bloc.add(const AllEntriesFiltersReset())).called(1);
      expect(find.byType(ChoiceChip), findsNothing);
    });

    testWidgets('sort icon button dispatches the sort order toggle', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );

      await tester.tap(find.byTooltip(AppStrings.sortNewestFirstTooltip));
      await tester.pump();

      verify(() => bloc.add(const AllEntriesSortOrderToggled())).called(1);
    });

    testWidgets('shows the oldest-first sort tooltip for oldest-first state', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(
          status: AllEntriesStatus.success,
          entries: [expenseEntry, incomeEntry],
          sortOrder: EntrySortOrder.oldestFirst,
        ),
      );

      expect(find.byTooltip(AppStrings.sortOldestFirstTooltip), findsOneWidget);
    });

    testWidgets('shows a no-matches message when filters hide every entry', (
      tester,
    ) async {
      await pumpView(
        tester,
        const AllEntriesState(
          status: AllEntriesStatus.success,
          filter: EntryFilter(kind: EntryKind.expense),
        ),
      );

      expect(find.text(AppStrings.noMatchingEntries), findsOneWidget);
      expect(find.text(AppStrings.noEntriesYet), findsNothing);
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as AssetImage).assetName,
        AppAssets.brokenDentalTools,
      );
    });

    testWidgets('tapping the date range chip opens the range picker', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );
      await openFilters(tester);

      await tester.tap(find.text(AppStrings.dateRangeFilter));
      await tester.pumpAndSettle();

      expect(find.byType(DateRangePickerDialog), findsOneWidget);
    });

    testWidgets('shows the failure message and retries', (tester) async {
      await pumpView(
        tester,
        const AllEntriesState(
          status: AllEntriesStatus.failure,
          failure: DatabaseFailure('disk full'),
        ),
      );

      expect(find.text(AppStrings.databaseFailure), findsOneWidget);

      await tester.tap(find.text(AppStrings.retry));
      verify(() => bloc.add(const AllEntriesDataRequested())).called(1);
    });

    testWidgets('tapping an entry opens the prefilled edit sheet', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );

      await tester.tap(find.text(MoneyFormatter.formatExpense(500)));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.editEntryTitle), findsOneWidget);
      expect(find.byTooltip(AppStrings.updateEntry), findsOneWidget);
      expect(find.byTooltip(AppStrings.deleteEntry), findsOneWidget);
      expect(find.text(MoneyFormatter.format(500)), findsOneWidget);
    });

    testWidgets('saving an edited entry shows Entry updated', (tester) async {
      when(
        () => updateEntry(
          original: expenseEntry,
          amount: 500,
          occurredAt: expenseEntry.occurredAt,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.cash,
          note: 'weekly shop',
        ),
      ).thenAnswer((_) async => Right<Failure, MoneyEntry>(expenseEntry));
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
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
          paymentMode: PaymentMode.cash,
          note: 'weekly shop',
        ),
      ).called(1);
      verifyNever(() => bloc.add(const AllEntriesDataRequested()));
      expect(find.text(AppStrings.entryUpdated), findsOneWidget);
    });

    testWidgets('deleting an entry shows Entry deleted', (tester) async {
      when(
        () => deleteEntry(id: 'entry-2'),
      ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );

      await tester.tap(find.text(MoneyFormatter.formatExpense(500)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(AppStrings.deleteEntry));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.deleteEntryConfirmTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.delete));
      await tester.pumpAndSettle();

      verify(() => deleteEntry(id: 'entry-2')).called(1);
      verifyNever(() => bloc.add(const AllEntriesDataRequested()));
      expect(find.text(AppStrings.entryDeleted), findsOneWidget);
    });

    testWidgets('dismissing the sheet does not reload or show a message', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );

      await tester.tap(find.text(MoneyFormatter.formatIncome(2500)));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.editEntryTitle), findsNothing);
      verifyNever(() => bloc.add(const AllEntriesDataRequested()));
      expect(find.text(AppStrings.entrySaved), findsNothing);
      expect(find.text(AppStrings.entryUpdated), findsNothing);
      expect(find.text(AppStrings.entryDeleted), findsNothing);
    });

    testWidgets('editing an income entry hides the category selector', (
      tester,
    ) async {
      await pumpView(
        tester,
        AllEntriesState(status: AllEntriesStatus.success, entries: entries),
      );

      await tester.tap(find.text(MoneyFormatter.formatIncome(2500)));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.editEntryTitle), findsOneWidget);
      expect(find.text(AppStrings.categoryLabel), findsNothing);
      final noteField = tester.widget<TextField>(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == AppStrings.noteLabel,
        ),
      );
      expect(noteField.controller!.text, 'consultation');
    });
  });
}
