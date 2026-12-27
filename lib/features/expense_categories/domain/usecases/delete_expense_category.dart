import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/expense_categories/domain/repositories/expense_category_repository.dart';
import 'package:dartz/dartz.dart';

/// Deletes a user expense category that no entries reference.
class DeleteExpenseCategory {
  DeleteExpenseCategory(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ExpenseCategoryRepository _repository;
  final DateTime Function() _clock;

  Future<Either<Failure, Unit>> call({required int id}) {
    return _repository.delete(id: id, now: _clock());
  }
}
