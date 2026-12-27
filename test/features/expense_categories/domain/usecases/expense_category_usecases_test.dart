import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/repositories/expense_category_repository.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/delete_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:burrr/features/expense_categories/domain/usecases/rename_expense_category.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockExpenseCategoryRepository extends Mock
    implements ExpenseCategoryRepository {}

void main() {
  final fixedNow = DateTime(2026, 12, 25, 10, 30);
  final createdAt = DateTime(2026, 12, 20);
  final category = ExpenseCategory(
    id: 2,
    name: 'Groceries',
    createdAt: createdAt,
    updatedAt: createdAt,
  );
  late _MockExpenseCategoryRepository repository;

  setUp(() {
    repository = _MockExpenseCategoryRepository();
  });

  group(GetExpenseCategories, () {
    test('returns the repository categories', () async {
      when(() => repository.getAll()).thenAnswer(
        (_) async => Right<Failure, List<ExpenseCategory>>([category]),
      );

      final result = await GetExpenseCategories(repository)();

      expect(result.getOrElse(() => []), [category]);
      verify(() => repository.getAll()).called(1);
    });

    test('passes the repository failure through', () async {
      const failure = DatabaseFailure('disk full');
      when(() => repository.getAll()).thenAnswer(
        (_) async => const Left<Failure, List<ExpenseCategory>>(failure),
      );

      final result = await GetExpenseCategories(repository)();

      expect(result, const Left<Failure, List<ExpenseCategory>>(failure));
    });
  });

  group(AddExpenseCategory, () {
    AddExpenseCategory createUseCase() =>
        AddExpenseCategory(repository, clock: () => fixedNow);

    test('trims the name and passes the clock time', () async {
      when(
        () => repository.add(name: 'Groceries', now: fixedNow),
      ).thenAnswer((_) async => Right<Failure, ExpenseCategory>(category));

      final result = await createUseCase()(name: '  Groceries  ');

      expect(result, Right<Failure, ExpenseCategory>(category));
      verify(() => repository.add(name: 'Groceries', now: fixedNow)).called(1);
    });

    test('rejects a blank name without calling the repository', () async {
      final result = await createUseCase()(name: '   ');

      expect(
        result,
        isA<Left<Failure, ExpenseCategory>>().having(
          (left) => left.value,
          'failure',
          isA<ValidationFailure>(),
        ),
      );
      verifyNever(
        () => repository.add(
          name: any(named: 'name'),
          now: any(named: 'now'),
        ),
      );
    });

    test('rejects a name over the maximum length', () async {
      final result = await createUseCase()(name: 'a' * 41);

      expect(
        result,
        isA<Left<Failure, ExpenseCategory>>().having(
          (left) => left.value,
          'failure',
          isA<ValidationFailure>(),
        ),
      );
      verifyNever(
        () => repository.add(
          name: any(named: 'name'),
          now: any(named: 'now'),
        ),
      );
    });

    test('passes a repository failure through', () async {
      const failure = ValidationFailure('Category name already exists');
      when(
        () => repository.add(name: 'Food', now: fixedNow),
      ).thenAnswer((_) async => const Left<Failure, ExpenseCategory>(failure));

      final result = await createUseCase()(name: 'Food');

      expect(result, const Left<Failure, ExpenseCategory>(failure));
    });
  });

  group(RenameExpenseCategory, () {
    RenameExpenseCategory createUseCase() =>
        RenameExpenseCategory(repository, clock: () => fixedNow);

    test('trims the name and passes id and clock time', () async {
      when(
        () => repository.rename(id: 2, name: 'Food', now: fixedNow),
      ).thenAnswer((_) async => const Right<Failure, Unit>(unit));

      final result = await createUseCase()(id: 2, name: '  Food  ');

      expect(result, const Right<Failure, Unit>(unit));
      verify(
        () => repository.rename(id: 2, name: 'Food', now: fixedNow),
      ).called(1);
    });

    test(
      'rejects blank and too-long names without calling the repository',
      () async {
        expect(
          await createUseCase()(id: 2, name: ''),
          isA<Left<Failure, Unit>>().having(
            (left) => left.value,
            'failure',
            isA<ValidationFailure>(),
          ),
        );
        expect(
          await createUseCase()(id: 2, name: 'a' * 41),
          isA<Left<Failure, Unit>>().having(
            (left) => left.value,
            'failure',
            isA<ValidationFailure>(),
          ),
        );
        verifyNever(
          () => repository.rename(
            id: any(named: 'id'),
            name: any(named: 'name'),
            now: any(named: 'now'),
          ),
        );
      },
    );

    test('passes a repository failure through', () async {
      const failure = ValidationFailure('Others cannot be renamed');
      when(
        () => repository.rename(id: 1, name: 'Misc', now: fixedNow),
      ).thenAnswer((_) async => const Left<Failure, Unit>(failure));

      final result = await createUseCase()(id: 1, name: 'Misc');

      expect(result, const Left<Failure, Unit>(failure));
    });
  });

  group(DeleteExpenseCategory, () {
    test('passes the id and clock time', () async {
      when(
        () => repository.delete(id: 2, now: fixedNow),
      ).thenAnswer((_) async => const Right<Failure, Unit>(unit));

      final result = await DeleteExpenseCategory(
        repository,
        clock: () => fixedNow,
      )(id: 2);

      expect(result, const Right<Failure, Unit>(unit));
      verify(() => repository.delete(id: 2, now: fixedNow)).called(1);
    });

    test('passes the repository failure through', () async {
      const failure = CategoryInUseFailure(3);
      when(
        () => repository.delete(id: 2, now: fixedNow),
      ).thenAnswer((_) async => const Left<Failure, Unit>(failure));

      final result = await DeleteExpenseCategory(
        repository,
        clock: () => fixedNow,
      )(id: 2);

      expect(result, const Left<Failure, Unit>(failure));
    });
  });
}
