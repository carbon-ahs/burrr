import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/repositories/expense_category_repository.dart';
import 'package:dartz/dartz.dart';

/// Validates the name and adds a new expense category.
class AddExpenseCategory {
  AddExpenseCategory(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ExpenseCategoryRepository _repository;
  final DateTime Function() _clock;

  Future<Either<Failure, ExpenseCategory>> call({required String name}) {
    final validation = validateExpenseCategoryName(name);
    if (validation != null) {
      return Future.value(Left(validation));
    }
    return _repository.add(name: name.trim(), now: _clock());
  }
}

/// Returns a validation failure when [name] is not a valid category name.
ValidationFailure? validateExpenseCategoryName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) {
    return const ValidationFailure('Category name is required');
  }
  if (trimmed.length > InputLimits.maxCategoryNameLength) {
    return const ValidationFailure('Category name is too long');
  }
  return null;
}
