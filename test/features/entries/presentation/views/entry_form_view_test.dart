import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/entries/domain/usecases/delete_entry.dart';
import 'package:burrr/features/entries/domain/usecases/update_entry.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_event.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_state.dart';
import 'package:burrr/features/entries/presentation/views/entry_form_view.dart';
import 'package:burrr/features/entries/presentation/widgets/quick_amount_chips.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryFormBloc extends MockBloc<EntryFormEvent, EntryFormState>
    implements EntryFormBloc {}

class _MockAddEntry extends Mock implements AddEntry {}

class _MockUpdateEntry extends Mock implements UpdateEntry {}

class _MockDeleteEntry extends Mock implements DeleteEntry {}

class _MockGetExpenseCategories extends Mock implements GetExpenseCategories {}

class _MockAddExpenseCategory extends Mock implements AddExpenseCategory {}

void main() {
  group(EntryFormView, () {
    final fixedNow = DateTime(2026, 12, 25, 9, 30);
    final occurredAt = DateTime(2026, 12, 24, 8);
    final createdAt = DateTime(2026, 12, 20, 8);
    final others = ExpenseCategory(
      id: ExpenseCategory.othersId,
      name: 'Others',
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
    );
    final groceries = ExpenseCategory(
      id: 2,
      name: 'Groceries',
      createdAt: createdAt,
      updatedAt: createdAt,
    );
    final expenseEntry = MoneyEntry(
      id: 'expense-1',
      amount: 500,
      kind: EntryKind.expense,
      categoryId: 2,
      categoryName: 'Groceries',
      occurredAt: occurredAt,
      paymentMode: PaymentMode.card,
      note: 'weekly',
      createdAt: createdAt,
      updatedAt: createdAt,
    );
    late _MockEntryFormBloc bloc;
    late _MockAddEntry addEntry;
    late _MockUpdateEntry updateEntry;
    late _MockDeleteEntry deleteEntry;
    late _MockGetExpenseCategories getExpenseCategories;
    late _MockAddExpenseCategory addExpenseCategory;

    setUp(() {
      bloc = _MockEntryFormBloc();
      addEntry = _MockAddEntry();
      updateEntry = _MockUpdateEntry();
      deleteEntry = _MockDeleteEntry();
      getExpenseCategories = _MockGetExpenseCategories();
      addExpenseCategory = _MockAddExpenseCategory();
    });

    void useTallSurface(WidgetTester tester) {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    Future<void> pumpView(
      WidgetTester tester,
      EntryFormState state, {
      bool settle = true,
    }) async {
      useTallSurface(tester);
      when(() => bloc.state).thenReturn(state);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<EntryFormBloc>.value(
              value: bloc,
              child: const EntryFormView(),
            ),
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      }
    }

    EntryFormBloc buildRealBloc() {
      return EntryFormBloc(
        addEntry: addEntry,
        updateEntry: updateEntry,
        deleteEntry: deleteEntry,
        getExpenseCategories: getExpenseCategories,
        addExpenseCategory: addExpenseCategory,
        defaultKind: EntryKind.income,
        clock: () => fixedNow,
      );
    }

    Future<EntryFormBloc> pumpRealView(WidgetTester tester) async {
      useTallSurface(tester);
      when(() => getExpenseCategories()).thenAnswer(
        (_) async => Right<Failure, List<ExpenseCategory>>([others, groceries]),
      );
      final realBloc = buildRealBloc();
      addTearDown(realBloc.close);
      realBloc.add(const EntryFormStarted());
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<EntryFormBloc>.value(
              value: realBloc,
              child: const EntryFormView(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return realBloc;
    }

    Finder dialogField() => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );

    Finder dialogButton(String label) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, label),
    );

    testWidgets('renders the new income form with amount, chips, and save', (
      tester,
    ) async {
      await pumpView(tester, EntryFormState(occurredAt: fixedNow));

      expect(find.text(AppStrings.newEntryTitle), findsOneWidget);
      expect(find.text(AppStrings.editEntryTitle), findsNothing);
      expect(find.text(AppStrings.incomeLabel), findsOneWidget);
      expect(find.text(AppStrings.expenseLabel), findsOneWidget);
      expect(find.text(MoneyFormatter.format(0)), findsOneWidget);
      for (final amount in QuickAmountChips.amounts) {
        expect(find.text(AppStrings.quickAmountLabel(amount)), findsOneWidget);
      }
      expect(find.byTooltip(AppStrings.saveEntry), findsOneWidget);
      expect(find.byTooltip(AppStrings.updateEntry), findsNothing);
      expect(find.byTooltip(AppStrings.deleteEntry), findsNothing);
      expect(find.text(AppStrings.categoryLabel), findsNothing);
      expect(find.text(AppStrings.newCategory), findsNothing);
      expect(find.text(AppStrings.clear), findsNothing);
    });

    testWidgets('forwards keypad, chip, and save taps to the bloc', (
      tester,
    ) async {
      await pumpView(tester, EntryFormState(occurredAt: fixedNow));

      await tester.tap(find.text(AppStrings.digit(7)));
      verify(() => bloc.add(const EntryFormDigitPressed(7))).called(1);

      await tester.tap(find.text(AppStrings.quickAmountLabel(500)));
      verify(() => bloc.add(const EntryFormQuickAmountAdded(500))).called(1);

      await tester.tap(find.byTooltip(AppStrings.saveEntry));
      verify(() => bloc.add(const EntryFormSubmitted())).called(1);
    });

    testWidgets('hides quick amount chips for an expense', (tester) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: ExpenseCategory.othersId,
          categories: [others, groceries],
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
      );

      for (final amount in QuickAmountChips.amounts) {
        expect(find.text(AppStrings.quickAmountLabel(amount)), findsNothing);
      }
      expect(find.text(AppStrings.categoryLabel), findsOneWidget);
    });

    testWidgets('shows the clear action when the amount is positive', (
      tester,
    ) async {
      await pumpView(
        tester,
        EntryFormState(occurredAt: fixedNow, amount: 1000),
      );

      expect(find.text(MoneyFormatter.format(1000)), findsOneWidget);
      expect(find.text(AppStrings.clear), findsOneWidget);

      await tester.tap(find.text(AppStrings.clear));
      verify(() => bloc.add(const EntryFormClearPressed())).called(1);
    });

    testWidgets('shows the amount validation message', (tester) async {
      await pumpView(
        tester,
        EntryFormState(occurredAt: fixedNow, showAmountError: true),
      );

      expect(find.text(AppStrings.amountRequiredError), findsOneWidget);
    });

    testWidgets('shows the database failure message', (tester) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: fixedNow,
          status: EntryFormStatus.failure,
          failure: const DatabaseFailure('disk full'),
        ),
      );

      expect(find.text(AppStrings.databaseFailure), findsOneWidget);
    });

    testWidgets('shows the entry not found failure message', (tester) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: fixedNow,
          status: EntryFormStatus.failure,
          failure: const EntryNotFoundFailure('missing'),
        ),
      );

      expect(find.text(AppStrings.entryNotFound), findsOneWidget);
    });

    testWidgets('switching to Expense emits the kind change', (tester) async {
      await pumpView(tester, EntryFormState(occurredAt: fixedNow));

      await tester.tap(find.text(AppStrings.expenseLabel));
      await tester.pump();

      verify(
        () => bloc.add(const EntryFormKindChanged(EntryKind.expense)),
      ).called(1);
    });

    testWidgets(
      'shows expense categories with Others selected, validation, and change',
      (tester) async {
        await pumpView(
          tester,
          EntryFormState(
            occurredAt: fixedNow,
            kind: EntryKind.expense,
            categoryId: ExpenseCategory.othersId,
            showCategoryError: true,
            categories: [others, groceries],
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
          ),
        );

        expect(find.text(AppStrings.categoryLabel), findsOneWidget);
        expect(find.text(AppStrings.othersCategoryName), findsOneWidget);
        expect(find.text(AppStrings.chooseCategoryError), findsOneWidget);
        expect(find.text(AppStrings.newCategory), findsOneWidget);

        await tester.tap(find.byType(DropdownButtonFormField<int>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Groceries').last);
        await tester.pumpAndSettle();

        verify(() => bloc.add(const EntryFormCategoryChanged(2))).called(1);
      },
    );

    testWidgets('shows category loading failure and retries', (tester) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: ExpenseCategory.othersId,
          categoryLoadStatus: EntryFormCategoryLoadStatus.failure,
          categoryLoadFailure: const DatabaseFailure('disk full'),
        ),
      );

      expect(find.text(AppStrings.categoriesLoadError), findsOneWidget);

      await tester.tap(find.text(AppStrings.retry));
      verify(
        () => bloc.add(const EntryFormCategoriesRetryRequested()),
      ).called(1);
    });

    testWidgets('opens the new category dialog and submits the typed name', (
      tester,
    ) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: fixedNow,
          kind: EntryKind.expense,
          categoryId: ExpenseCategory.othersId,
          categories: [others, groceries],
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
      );

      await tester.tap(find.text(AppStrings.newCategory));
      await tester.pumpAndSettle();

      verify(() => bloc.add(const EntryFormCategoryDialogOpened())).called(1);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text(AppStrings.addCategory), findsOneWidget);

      await tester.enterText(dialogField(), 'Travel');
      await tester.tap(dialogButton(AppStrings.save));
      await tester.pump();

      verify(
        () => bloc.add(const EntryFormCategoryCreated('Travel')),
      ).called(1);

      await tester.tap(find.text(AppStrings.cancel));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets(
      'creating a category closes the dialog and selects the new category',
      (tester) async {
        final travel = ExpenseCategory(
          id: 3,
          name: 'Travel',
          createdAt: fixedNow,
          updatedAt: fixedNow,
        );
        when(
          () => addExpenseCategory(name: 'Travel'),
        ).thenAnswer((_) async => Right<Failure, ExpenseCategory>(travel));
        final realBloc = await pumpRealView(tester);

        await tester.tap(find.text(AppStrings.expenseLabel));
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.newCategory));
        await tester.pumpAndSettle();
        await tester.enterText(dialogField(), 'Travel');
        await tester.tap(dialogButton(AppStrings.save));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(realBloc.state.categoryId, 3);
        expect(realBloc.state.categories, [others, groceries, travel]);
        expect(find.text('Travel'), findsOneWidget);
        verify(() => addExpenseCategory(name: 'Travel')).called(1);
      },
    );

    testWidgets(
      'keeps the category dialog open on failure and clears it on reopen',
      (tester) async {
        when(() => addExpenseCategory(name: 'food')).thenAnswer(
          (_) async => const Left<Failure, ExpenseCategory>(
            ValidationFailure('duplicate'),
          ),
        );
        await pumpRealView(tester);

        await tester.tap(find.text(AppStrings.expenseLabel));
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.newCategory));
        await tester.pumpAndSettle();
        await tester.enterText(dialogField(), 'food');
        await tester.tap(dialogButton(AppStrings.save));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(AppStrings.validationFailure),
          ),
          findsOneWidget,
        );

        await tester.tap(find.text(AppStrings.cancel));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);

        await tester.tap(find.text(AppStrings.newCategory));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(AppStrings.validationFailure),
          ),
          findsNothing,
        );
      },
    );

    testWidgets('prefills an edited expense and submits an update', (
      tester,
    ) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: occurredAt,
          amount: 500,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.card,
          note: 'weekly',
          editingEntry: expenseEntry,
          categories: [others, groceries],
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
      );

      expect(find.text(AppStrings.editEntryTitle), findsOneWidget);
      expect(find.text(AppStrings.newEntryTitle), findsNothing);
      expect(find.byTooltip(AppStrings.updateEntry), findsOneWidget);
      expect(find.byTooltip(AppStrings.saveEntry), findsNothing);
      expect(find.byTooltip(AppStrings.deleteEntry), findsOneWidget);
      expect(find.text(MoneyFormatter.format(500)), findsOneWidget);
      final noteField = tester.widget<TextField>(find.byType(TextField));
      expect(noteField.controller!.text, 'weekly');
      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text(AppStrings.paymentModeCard), findsOneWidget);

      await tester.tap(find.byTooltip(AppStrings.updateEntry));
      verify(() => bloc.add(const EntryFormSubmitted())).called(1);
    });

    testWidgets('cancelling the delete confirmation keeps the entry', (
      tester,
    ) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: occurredAt,
          amount: 500,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.card,
          note: 'weekly',
          editingEntry: expenseEntry,
          categories: [others, groceries],
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
      );

      await tester.tap(find.byTooltip(AppStrings.deleteEntry));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.deleteEntryConfirmTitle), findsOneWidget);
      expect(find.text(AppStrings.deleteEntryConfirmMessage), findsOneWidget);

      await tester.tap(find.text(AppStrings.cancel));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      verifyNever(() => bloc.add(const EntryFormDeleteRequested()));
      verifyNever(() => bloc.add(const EntryFormSubmitted()));
    });

    testWidgets('confirming deletion emits the delete request', (tester) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: occurredAt,
          amount: 500,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.card,
          note: 'weekly',
          editingEntry: expenseEntry,
          categories: [others, groceries],
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
      );

      await tester.tap(find.byTooltip(AppStrings.deleteEntry));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton(AppStrings.delete));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      verify(() => bloc.add(const EntryFormDeleteRequested())).called(1);
    });

    testWidgets('disables saving while submitting', (tester) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: fixedNow,
          amount: 1000,
          status: EntryFormStatus.submitting,
        ),
        settle: false,
      );

      final saveFinder = find.byWidgetPredicate(
        (widget) =>
            widget is IconButton && widget.tooltip == AppStrings.saveEntry,
      );
      final saveButton = tester.widget<IconButton>(saveFinder);
      expect(saveButton.onPressed, isNull);
      expect(find.text(AppStrings.saveEntry), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('disables update and delete while deleting', (tester) async {
      await pumpView(
        tester,
        EntryFormState(
          occurredAt: occurredAt,
          amount: 500,
          kind: EntryKind.expense,
          categoryId: 2,
          paymentMode: PaymentMode.card,
          note: 'weekly',
          editingEntry: expenseEntry,
          status: EntryFormStatus.deleting,
          categories: [others, groceries],
          categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
        ),
        settle: false,
      );

      final updateFinder = find.byWidgetPredicate(
        (widget) =>
            widget is IconButton && widget.tooltip == AppStrings.updateEntry,
      );
      final updateButton = tester.widget<IconButton>(updateFinder);
      expect(updateButton.onPressed, isNull);

      final deleteFinder = find.byWidgetPredicate(
        (widget) =>
            widget is IconButton && widget.tooltip == AppStrings.deleteEntry,
      );
      final deleteButton = tester.widget<IconButton>(deleteFinder);
      expect(deleteButton.onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    for (final result in EntryFormResult.values) {
      testWidgets('closes the sheet with ${result.name} after success', (
        tester,
      ) async {
        useTallSurface(tester);
        final states = StreamController<EntryFormState>.broadcast();
        addTearDown(states.close);
        final initial = EntryFormState(occurredAt: fixedNow, amount: 1000);
        whenListen(bloc, states.stream, initialState: initial);
        EntryFormResult? poppedResult;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      poppedResult =
                          await showModalBottomSheet<EntryFormResult>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => BlocProvider<EntryFormBloc>.value(
                              value: bloc,
                              child: const EntryFormView(),
                            ),
                          );
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.byType(EntryFormView), findsOneWidget);

        states.add(
          EntryFormState(
            occurredAt: fixedNow,
            amount: 1000,
            status: EntryFormStatus.success,
            result: result,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(EntryFormView), findsNothing);
        expect(poppedResult, result);
      });
    }
  });
}
