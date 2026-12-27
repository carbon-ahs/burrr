import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/expense_categories/domain/repositories/expense_category_repository.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:dartz/dartz.dart';

/// Validates the new name and renames an expense category.
class RenameExpenseCategory {
  RenameExpenseCategory(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ExpenseCategoryRepository _repository;
  final DateTime Function() _clock;

  Future<Either<Failure, Unit>> call({required int id, required String name}) {
    final validation = validateExpenseCategoryName(name);
    if (validation != null) {
      return Future.value(Left(validation));
    }
    return _repository.rename(id: id, name: name.trim(), now: _clock());
  }
}
