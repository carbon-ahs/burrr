import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/delete_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:burrr/features/expense_categories/domain/usecases/rename_expense_category.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_bloc.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_event.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_state.dart';
import 'package:burrr/features/expense_categories/presentation/views/expense_categories_view.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockExpenseCategoriesBloc
    extends MockBloc<ExpenseCategoriesEvent, ExpenseCategoriesState>
    implements ExpenseCategoriesBloc {}

class _MockGetExpenseCategories extends Mock implements GetExpenseCategories {}

class _MockAddExpenseCategory extends Mock implements AddExpenseCategory {}

class _MockRenameExpenseCategory extends Mock
    implements RenameExpenseCategory {}

class _MockDeleteExpenseCategory extends Mock
    implements DeleteExpenseCategory {}

void main() {
  group(ExpenseCategoriesView, () {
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
    final rent = ExpenseCategory(
      id: 3,
      name: 'Rent',
      createdAt: createdAt,
      updatedAt: createdAt,
    );
    late _MockExpenseCategoriesBloc bloc;
    late _MockGetExpenseCategories getExpenseCategories;
    late _MockAddExpenseCategory addExpenseCategory;
    late _MockRenameExpenseCategory renameExpenseCategory;
    late _MockDeleteExpenseCategory deleteExpenseCategory;

    setUp(() {
      bloc = _MockExpenseCategoriesBloc();
      getExpenseCategories = _MockGetExpenseCategories();
      addExpenseCategory = _MockAddExpenseCategory();
      renameExpenseCategory = _MockRenameExpenseCategory();
      deleteExpenseCategory = _MockDeleteExpenseCategory();
    });

    Future<void> pumpMockView(
      WidgetTester tester,
      ExpenseCategoriesState state, {
      bool settle = true,
    }) async {
      when(() => bloc.state).thenReturn(state);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<ExpenseCategoriesBloc>.value(
            value: bloc,
            child: const ExpenseCategoriesView(),
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      }
    }

    ExpenseCategoriesBloc buildRealBloc() {
      return ExpenseCategoriesBloc(
        getExpenseCategories: getExpenseCategories,
        addExpenseCategory: addExpenseCategory,
        renameExpenseCategory: renameExpenseCategory,
        deleteExpenseCategory: deleteExpenseCategory,
      );
    }

    Future<ExpenseCategoriesBloc> pumpRealView(
      WidgetTester tester, {
      List<ExpenseCategory> categories = const [],
    }) async {
      when(() => getExpenseCategories()).thenAnswer(
        (_) async => Right<Failure, List<ExpenseCategory>>(
          categories.isEmpty ? [others, groceries, rent] : categories,
        ),
      );
      final realBloc = buildRealBloc();
      addTearDown(realBloc.close);
      realBloc.add(const ExpenseCategoriesStarted());
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<ExpenseCategoriesBloc>.value(
            value: realBloc,
            child: const ExpenseCategoriesView(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return realBloc;
    }

    testWidgets(
      'renders each category and locks Others without edit or delete icons',
      (tester) async {
        await pumpMockView(
          tester,
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries, rent],
          ),
        );

        expect(find.text(AppStrings.expenseCategoriesTitle), findsOneWidget);
        expect(find.text('Others'), findsOneWidget);
        expect(find.text('Groceries'), findsOneWidget);
        expect(find.text('Rent'), findsOneWidget);
        expect(find.byIcon(Icons.lock_outline), findsOneWidget);
        expect(
          find.byTooltip(AppStrings.defaultCategoryTooltip),
          findsOneWidget,
        );
        expect(find.byTooltip(AppStrings.renameCategory), findsNWidgets(2));
        expect(find.byTooltip(AppStrings.deleteCategory), findsNWidgets(2));
        expect(find.byIcon(Icons.add), findsOneWidget);
      },
    );

    testWidgets('shows a spinner on the first load', (tester) async {
      await pumpMockView(
        tester,
        const ExpenseCategoriesState(),
        settle: false,
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('keeps showing categories while refreshing', (tester) async {
      await pumpMockView(
        tester,
        ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.loading,
          categories: [others, groceries],
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Groceries'), findsOneWidget);
    });

    testWidgets('shows the failure message and retries', (tester) async {
      await pumpMockView(
        tester,
        const ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.failure,
          failure: DatabaseFailure('disk full'),
        ),
      );

      expect(find.text(AppStrings.databaseFailure), findsOneWidget);

      await tester.tap(find.text(AppStrings.retry));
      verify(() => bloc.add(const ExpenseCategoriesRetryRequested())).called(1);
    });

    testWidgets('adds a category, closes the dialog, and returns to idle', (
      tester,
    ) async {
      final travel = ExpenseCategory(
        id: 4,
        name: 'Travel',
        createdAt: createdAt,
        updatedAt: createdAt,
      );
      when(
        () => addExpenseCategory(name: '  Travel  '),
      ).thenAnswer((_) async => Right<Failure, ExpenseCategory>(travel));
      final realBloc = await pumpRealView(tester);

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.addCategory), findsNWidgets(2));

      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        '  Travel  ',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, AppStrings.save),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Travel'), findsOneWidget);
      expect(realBloc.state.actionStatus, ExpenseCategoriesActionStatus.idle);
      verify(() => addExpenseCategory(name: '  Travel  ')).called(1);
    });

    testWidgets(
      'keeps the add dialog open with an error and clears it on cancel',
      (tester) async {
        when(() => addExpenseCategory(name: 'food')).thenAnswer(
          (_) async => const Left<Failure, ExpenseCategory>(
            ValidationFailure('duplicate'),
          ),
        );
        final realBloc = await pumpRealView(tester);

        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          ),
          'food',
        );
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(FilledButton, AppStrings.save),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(AppStrings.validationFailure),
          ),
          findsOneWidget,
        );
        expect(find.text('Groceries'), findsOneWidget);

        await tester.tap(find.text(AppStrings.cancel));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(realBloc.state.actionStatus, ExpenseCategoriesActionStatus.idle);
        expect(realBloc.state.actionFailure, isNull);
      },
    );

    testWidgets(
      'renames a category with a prefilled dialog and closes on success',
      (tester) async {
        when(
          () => renameExpenseCategory(id: 2, name: 'Food'),
        ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
        final realBloc = await pumpRealView(tester);

        await tester.tap(find.byTooltip(AppStrings.renameCategory).first);
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.renameCategory), findsOneWidget);
        final dialogField = tester.widget<TextField>(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          ),
        );
        expect(dialogField.controller!.text, 'Groceries');

        await tester.enterText(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          ),
          'Food',
        );
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(FilledButton, AppStrings.save),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Food'), findsOneWidget);
        expect(find.text('Groceries'), findsNothing);
        expect(realBloc.state.actionStatus, ExpenseCategoriesActionStatus.idle);
        verify(() => renameExpenseCategory(id: 2, name: 'Food')).called(1);
      },
    );

    testWidgets('keeps the rename dialog open on failure', (tester) async {
      when(() => renameExpenseCategory(id: 2, name: 'food')).thenAnswer(
        (_) async => const Left<Failure, Unit>(ValidationFailure('duplicate')),
      );
      final realBloc = await pumpRealView(tester);

      await tester.tap(find.byTooltip(AppStrings.renameCategory).first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'food',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, AppStrings.save),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(AppStrings.validationFailure),
        ),
        findsOneWidget,
      );
      expect(find.text('Groceries'), findsOneWidget);

      await tester.tap(find.text(AppStrings.cancel));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(realBloc.state.actionStatus, ExpenseCategoriesActionStatus.idle);
    });

    testWidgets('cancelling the delete dialog does not delete', (tester) async {
      final realBloc = await pumpRealView(tester);

      await tester.tap(find.byTooltip(AppStrings.deleteCategory).first);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.deleteCategoryConfirmTitle), findsOneWidget);
      expect(
        find.text(AppStrings.deleteCategoryConfirmMessage),
        findsOneWidget,
      );

      await tester.tap(find.text(AppStrings.cancel));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Groceries'), findsOneWidget);
      verifyNever(() => deleteExpenseCategory(id: 2));
      expect(realBloc.state.actionStatus, ExpenseCategoriesActionStatus.idle);
    });

    testWidgets('deletes a category and closes the confirmation dialog', (
      tester,
    ) async {
      when(
        () => deleteExpenseCategory(id: 2),
      ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
      final realBloc = await pumpRealView(tester);

      await tester.tap(find.byTooltip(AppStrings.deleteCategory).first);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, AppStrings.delete),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Groceries'), findsNothing);
      expect(find.text('Rent'), findsOneWidget);
      expect(realBloc.state.actionStatus, ExpenseCategoriesActionStatus.idle);
      verify(() => deleteExpenseCategory(id: 2)).called(1);
    });

    testWidgets(
      'keeps an in-use category and explains how many entries reference it',
      (tester) async {
        when(() => deleteExpenseCategory(id: 2)).thenAnswer(
          (_) async => const Left<Failure, Unit>(CategoryInUseFailure(2)),
        );
        final realBloc = await pumpRealView(tester);

        await tester.tap(find.byTooltip(AppStrings.deleteCategory).first);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(FilledButton, AppStrings.delete),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(AppStrings.categoryInUse(2)),
          ),
          findsOneWidget,
        );
        expect(find.text('Groceries'), findsOneWidget);

        await tester.tap(find.text(AppStrings.cancel));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(realBloc.state.actionStatus, ExpenseCategoriesActionStatus.idle);
      },
    );
  });
}
