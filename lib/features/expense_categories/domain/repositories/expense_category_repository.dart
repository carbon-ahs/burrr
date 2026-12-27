import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:dartz/dartz.dart';

/// Contract for storing and reading expense categories.
abstract class ExpenseCategoryRepository {
  /// All active categories ordered by id ascending (Others first).
  Future<Either<Failure, List<ExpenseCategory>>> getAll();

  /// Inserts a new category and returns it with its generated id.
  Future<Either<Failure, ExpenseCategory>> add({
    required String name,
    required DateTime now,
  });

  /// Renames an active user category and records it in the sync outbox.
  Future<Either<Failure, Unit>> rename({
    required int id,
    required String name,
    required DateTime now,
  });

  /// Soft-deletes an unused user category and records it in the sync outbox.
  Future<Either<Failure, Unit>> delete({
    required int id,
    required DateTime now,
  });
}
