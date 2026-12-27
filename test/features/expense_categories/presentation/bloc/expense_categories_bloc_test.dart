import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/delete_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:burrr/features/expense_categories/domain/usecases/rename_expense_category.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_bloc.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_event.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_state.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetExpenseCategories extends Mock implements GetExpenseCategories {}

class _MockAddExpenseCategory extends Mock implements AddExpenseCategory {}

class _MockRenameExpenseCategory extends Mock
    implements RenameExpenseCategory {}

class _MockDeleteExpenseCategory extends Mock
    implements DeleteExpenseCategory {}

void main() {
  group(ExpenseCategoriesBloc, () {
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
    late _MockGetExpenseCategories getExpenseCategories;
    late _MockAddExpenseCategory addExpenseCategory;
    late _MockRenameExpenseCategory renameExpenseCategory;
    late _MockDeleteExpenseCategory deleteExpenseCategory;

    setUp(() {
      getExpenseCategories = _MockGetExpenseCategories();
      addExpenseCategory = _MockAddExpenseCategory();
      renameExpenseCategory = _MockRenameExpenseCategory();
      deleteExpenseCategory = _MockDeleteExpenseCategory();
    });

    ExpenseCategoriesBloc buildBloc() {
      return ExpenseCategoriesBloc(
        getExpenseCategories: getExpenseCategories,
        addExpenseCategory: addExpenseCategory,
        renameExpenseCategory: renameExpenseCategory,
        deleteExpenseCategory: deleteExpenseCategory,
      );
    }

    group('ExpenseCategoriesStarted', () {
      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'emits loading then success with active categories',
        setUp: () {
          when(() => getExpenseCategories()).thenAnswer(
            (_) async => Right<Failure, List<ExpenseCategory>>([
              others,
              groceries,
              rent,
            ]),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoriesStarted()),
        expect: () => [
          const ExpenseCategoriesState(status: ExpenseCategoriesStatus.loading),
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries, rent],
          ),
        ],
        verify: (_) {
          verify(() => getExpenseCategories()).called(1);
        },
      );

      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'emits loading then failure when loading fails',
        setUp: () {
          const failure = DatabaseFailure('disk full');
          when(() => getExpenseCategories()).thenAnswer(
            (_) async => const Left<Failure, List<ExpenseCategory>>(failure),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoriesStarted()),
        expect: () => [
          const ExpenseCategoriesState(status: ExpenseCategoriesStatus.loading),
          const ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.failure,
            failure: DatabaseFailure('disk full'),
          ),
        ],
        errors: () => [isA<DatabaseFailure>()],
      );

      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'shows loading while keeping categories visible during refresh',
        setUp: () {
          when(() => getExpenseCategories()).thenAnswer(
            (_) async => Right<Failure, List<ExpenseCategory>>([
              others,
              groceries,
              rent,
            ]),
          );
        },
        seed: () => ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.failure,
          categories: [others, groceries],
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoriesStarted()),
        expect: () => [
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.loading,
            categories: [others, groceries],
          ),
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries, rent],
          ),
        ],
      );
    });

    group('ExpenseCategoriesRetryRequested', () {
      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'retries loading and emits the categories',
        setUp: () {
          when(() => getExpenseCategories()).thenAnswer(
            (_) async =>
                Right<Failure, List<ExpenseCategory>>([others, groceries]),
          );
        },
        seed: () => const ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.failure,
          failure: DatabaseFailure('disk full'),
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoriesRetryRequested()),
        expect: () => [
          const ExpenseCategoriesState(status: ExpenseCategoriesStatus.loading),
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries],
          ),
        ],
        verify: (_) {
          verify(() => getExpenseCategories()).called(1);
        },
      );

      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'reports a repeated loading failure',
        setUp: () {
          const failure = DatabaseFailure('disk full');
          when(() => getExpenseCategories()).thenAnswer(
            (_) async => const Left<Failure, List<ExpenseCategory>>(failure),
          );
        },
        seed: () => const ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.failure,
          failure: DatabaseFailure('old failure'),
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoriesRetryRequested()),
        expect: () => [
          const ExpenseCategoriesState(status: ExpenseCategoriesStatus.loading),
          const ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.failure,
            failure: DatabaseFailure('disk full'),
          ),
        ],
        errors: () => [isA<DatabaseFailure>()],
      );
    });

    group('ExpenseCategoryAdded', () {
      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'adds a category and keeps the list ordered by id',
        setUp: () {
          when(
            () => addExpenseCategory(name: 'Groceries'),
          ).thenAnswer((_) async => Right<Failure, ExpenseCategory>(groceries));
        },
        seed: () => ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.success,
          categories: [others, rent],
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoryAdded(name: 'Groceries')),
        expect: () => [
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, rent],
            actionStatus: ExpenseCategoriesActionStatus.submitting,
          ),
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries, rent],
            actionStatus: ExpenseCategoriesActionStatus.success,
          ),
        ],
        verify: (_) {
          verify(() => addExpenseCategory(name: 'Groceries')).called(1);
        },
      );

      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'reports a duplicate category failure without changing the list',
        setUp: () {
          const failure = ValidationFailure('Category name already exists');
          when(() => addExpenseCategory(name: 'food')).thenAnswer(
            (_) async => const Left<Failure, ExpenseCategory>(failure),
          );
        },
        seed: () => ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.success,
          categories: [others, groceries],
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoryAdded(name: 'food')),
        expect: () => [
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries],
            actionStatus: ExpenseCategoriesActionStatus.submitting,
          ),
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries],
            actionStatus: ExpenseCategoriesActionStatus.failure,
            actionFailure: const ValidationFailure(
              'Category name already exists',
            ),
          ),
        ],
        errors: () => [isA<ValidationFailure>()],
      );

      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'ignores adding while another action is submitting',
        seed: () => const ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.success,
          actionStatus: ExpenseCategoriesActionStatus.submitting,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoryAdded(name: 'Groceries')),
        expect: () => [],
        verify: (_) {
          verifyNever(() => addExpenseCategory(name: 'Groceries'));
        },
      );
    });

    group('ExpenseCategoryRenamed', () {
      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'updates the trimmed name while keeping timestamps and order',
        setUp: () {
          when(
            () => renameExpenseCategory(id: 2, name: '  Food  '),
          ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
        },
        seed: () => ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.success,
          categories: [others, groceries, rent],
        ),
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const ExpenseCategoryRenamed(id: 2, name: '  Food  ')),
        expect: () => [
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries, rent],
            actionStatus: ExpenseCategoriesActionStatus.submitting,
          ),
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [
              others,
              ExpenseCategory(
                id: 2,
                name: 'Food',
                createdAt: createdAt,
                updatedAt: createdAt,
              ),
              rent,
            ],
            actionStatus: ExpenseCategoriesActionStatus.success,
          ),
        ],
        verify: (_) {
          verify(
            () => renameExpenseCategory(id: 2, name: '  Food  '),
          ).called(1);
        },
      );

      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'keeps the old name on a rename failure',
        setUp: () {
          const failure = ValidationFailure('Others cannot be renamed');
          when(
            () => renameExpenseCategory(id: 1, name: 'Misc'),
          ).thenAnswer((_) async => const Left<Failure, Unit>(failure));
        },
        seed: () => ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.success,
          categories: [others, groceries],
        ),
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const ExpenseCategoryRenamed(id: 1, name: 'Misc')),
        expect: () => [
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries],
            actionStatus: ExpenseCategoriesActionStatus.submitting,
          ),
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries],
            actionStatus: ExpenseCategoriesActionStatus.failure,
            actionFailure: const ValidationFailure('Others cannot be renamed'),
          ),
        ],
        errors: () => [isA<ValidationFailure>()],
      );

      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'ignores renaming after a previous rename failure is still shown? no,'
        ' clears previous action failure when retrying',
        setUp: () {
          when(
            () => renameExpenseCategory(id: 2, name: 'Food'),
          ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
        },
        seed: () => ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.success,
          categories: [others, groceries],
          actionStatus: ExpenseCategoriesActionStatus.failure,
          actionFailure: const ValidationFailure('duplicate'),
        ),
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const ExpenseCategoryRenamed(id: 2, name: 'Food')),
        expect: () => [
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries],
            actionStatus: ExpenseCategoriesActionStatus.submitting,
          ),
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [
              others,
              ExpenseCategory(
                id: 2,
                name: 'Food',
                createdAt: createdAt,
                updatedAt: createdAt,
              ),
            ],
            actionStatus: ExpenseCategoriesActionStatus.success,
          ),
        ],
      );
    });

    group('ExpenseCategoryDeleted', () {
      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'removes a deleted category from the list',
        setUp: () {
          when(
            () => deleteExpenseCategory(id: 2),
          ).thenAnswer((_) async => const Right<Failure, Unit>(unit));
        },
        seed: () => ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.success,
          categories: [others, groceries, rent],
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoryDeleted(id: 2)),
        expect: () => [
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries, rent],
            actionStatus: ExpenseCategoriesActionStatus.submitting,
          ),
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, rent],
            actionStatus: ExpenseCategoriesActionStatus.success,
          ),
        ],
        verify: (_) {
          verify(() => deleteExpenseCategory(id: 2)).called(1);
        },
      );

      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'keeps an in-use category and carries the entry count',
        setUp: () {
          const failure = CategoryInUseFailure(3);
          when(
            () => deleteExpenseCategory(id: 2),
          ).thenAnswer((_) async => const Left<Failure, Unit>(failure));
        },
        seed: () => ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.success,
          categories: [others, groceries, rent],
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoryDeleted(id: 2)),
        expect: () => [
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries, rent],
            actionStatus: ExpenseCategoriesActionStatus.submitting,
          ),
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries, rent],
            actionStatus: ExpenseCategoriesActionStatus.failure,
            actionFailure: const CategoryInUseFailure(3),
          ),
        ],
        errors: () => [isA<CategoryInUseFailure>()],
      );

      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'ignores deleting while another action is submitting',
        seed: () => ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.success,
          categories: [others, groceries],
          actionStatus: ExpenseCategoriesActionStatus.submitting,
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoryDeleted(id: 2)),
        expect: () => [],
        verify: (_) {
          verifyNever(() => deleteExpenseCategory(id: 2));
        },
      );
    });

    group('ExpenseCategoriesActionCleared', () {
      blocTest<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        'resets action outcome and failure to idle',
        seed: () => ExpenseCategoriesState(
          status: ExpenseCategoriesStatus.success,
          categories: [others, groceries],
          actionStatus: ExpenseCategoriesActionStatus.failure,
          actionFailure: const ValidationFailure('duplicate'),
        ),
        build: buildBloc,
        act: (bloc) => bloc.add(const ExpenseCategoriesActionCleared()),
        expect: () => [
          ExpenseCategoriesState(
            status: ExpenseCategoriesStatus.success,
            categories: [others, groceries],
          ),
        ],
      );
    });
  });
}
