import 'package:burrr/core/error/exceptions.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/expense_categories/data/datasources/expense_category_local_data_source.dart';
import 'package:burrr/features/expense_categories/data/repositories/expense_category_repository_impl.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockExpenseCategoryLocalDataSource extends Mock
    implements ExpenseCategoryLocalDataSource {}

void main() {
  group(ExpenseCategoryRepositoryImpl, () {
    final now = DateTime(2026, 12, 25, 10, 30);
    final category = ExpenseCategory(
      id: 2,
      name: 'Groceries',
      createdAt: now,
      updatedAt: now,
    );
    late _MockExpenseCategoryLocalDataSource dataSource;

    setUp(() {
      dataSource = _MockExpenseCategoryLocalDataSource();
    });

    test('getAll returns active categories', () async {
      when(
        () => dataSource.getCategories(),
      ).thenAnswer((_) async => [category]);

      final result = await ExpenseCategoryRepositoryImpl(dataSource).getAll();

      expect(result.fold((failure) => failure, (categories) => categories), [
        category,
      ]);
    });

    test('getAll maps DatabaseException to DatabaseFailure', () async {
      when(
        () => dataSource.getCategories(),
      ).thenThrow(const DatabaseException('disk full'));

      final result = await ExpenseCategoryRepositoryImpl(dataSource).getAll();

      expect(
        result,
        const Left<Failure, List<ExpenseCategory>>(
          DatabaseFailure('disk full'),
        ),
      );
    });

    test('add forwards the name and time and returns the category', () async {
      when(
        () => dataSource.insertCategory(name: 'Groceries', now: now),
      ).thenAnswer((_) async => category);

      final result = await ExpenseCategoryRepositoryImpl(
        dataSource,
      ).add(name: 'Groceries', now: now);

      expect(result, Right<Failure, ExpenseCategory>(category));
      verify(
        () => dataSource.insertCategory(name: 'Groceries', now: now),
      ).called(1);
    });

    test('add maps ValidationException to ValidationFailure', () async {
      when(
        () => dataSource.insertCategory(name: 'food', now: now),
      ).thenThrow(const ValidationException('Category name already exists'));

      final result = await ExpenseCategoryRepositoryImpl(
        dataSource,
      ).add(name: 'food', now: now);

      expect(
        result,
        const Left<Failure, ExpenseCategory>(
          ValidationFailure('Category name already exists'),
        ),
      );
    });

    test('add maps unexpected errors to UnexpectedFailure', () async {
      when(
        () => dataSource.insertCategory(name: 'Food', now: now),
      ).thenThrow(StateError('boom'));

      final result = await ExpenseCategoryRepositoryImpl(
        dataSource,
      ).add(name: 'Food', now: now);

      expect(
        result,
        isA<Left<Failure, ExpenseCategory>>().having(
          (left) => left.value,
          'failure',
          isA<UnexpectedFailure>(),
        ),
      );
    });

    test('rename forwards arguments and returns unit on success', () async {
      when(
        () => dataSource.updateCategoryName(id: 2, name: 'Food', now: now),
      ).thenAnswer((_) async {});

      final result = await ExpenseCategoryRepositoryImpl(
        dataSource,
      ).rename(id: 2, name: 'Food', now: now);

      expect(result, const Right<Failure, Unit>(unit));
      verify(
        () => dataSource.updateCategoryName(id: 2, name: 'Food', now: now),
      ).called(1);
    });

    test('rename maps ValidationException to ValidationFailure', () async {
      when(
        () => dataSource.updateCategoryName(id: 1, name: 'Food', now: now),
      ).thenThrow(const ValidationException('Others cannot be renamed'));

      final result = await ExpenseCategoryRepositoryImpl(
        dataSource,
      ).rename(id: 1, name: 'Food', now: now);

      expect(
        result,
        const Left<Failure, Unit>(
          ValidationFailure('Others cannot be renamed'),
        ),
      );
    });

    test('delete returns unit on success', () async {
      when(
        () => dataSource.deleteCategory(id: 2, now: now),
      ).thenAnswer((_) async {});

      final result = await ExpenseCategoryRepositoryImpl(
        dataSource,
      ).delete(id: 2, now: now);

      expect(result, const Right<Failure, Unit>(unit));
      verify(() => dataSource.deleteCategory(id: 2, now: now)).called(1);
    });

    test(
      'delete maps CategoryInUseException to CategoryInUseFailure',
      () async {
        when(
          () => dataSource.deleteCategory(id: 2, now: now),
        ).thenThrow(const CategoryInUseException(3));

        final result = await ExpenseCategoryRepositoryImpl(
          dataSource,
        ).delete(id: 2, now: now);

        expect(result, const Left<Failure, Unit>(CategoryInUseFailure(3)));
      },
    );

    test('delete maps DatabaseException to DatabaseFailure', () async {
      when(
        () => dataSource.deleteCategory(id: 2, now: now),
      ).thenThrow(const DatabaseException('disk full'));

      final result = await ExpenseCategoryRepositoryImpl(
        dataSource,
      ).delete(id: 2, now: now);

      expect(result, const Left<Failure, Unit>(DatabaseFailure('disk full')));
    });
  });
}
