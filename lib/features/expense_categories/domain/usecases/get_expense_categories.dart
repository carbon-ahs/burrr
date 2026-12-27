import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/repositories/expense_category_repository.dart';
import 'package:dartz/dartz.dart';

/// Loads all active expense categories.
class GetExpenseCategories {
  const GetExpenseCategories(this._repository);

  final ExpenseCategoryRepository _repository;

  Future<Either<Failure, List<ExpenseCategory>>> call() {
    return _repository.getAll();
  }
}
