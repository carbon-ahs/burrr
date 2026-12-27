import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/repository/base_repository.dart';
import 'package:burrr/features/expense_categories/data/datasources/expense_category_local_data_source.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/repositories/expense_category_repository.dart';
import 'package:dartz/dartz.dart';

class ExpenseCategoryRepositoryImpl extends BaseRepository
    implements ExpenseCategoryRepository {
  ExpenseCategoryRepositoryImpl(this._localDataSource);

  final ExpenseCategoryLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, List<ExpenseCategory>>> getAll() {
    return execute(_localDataSource.getCategories);
  }

  @override
  Future<Either<Failure, ExpenseCategory>> add({
    required String name,
    required DateTime now,
  }) {
    return execute(() => _localDataSource.insertCategory(name: name, now: now));
  }

  @override
  Future<Either<Failure, Unit>> rename({
    required int id,
    required String name,
    required DateTime now,
  }) {
    return execute(() async {
      await _localDataSource.updateCategoryName(id: id, name: name, now: now);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> delete({
    required int id,
    required DateTime now,
  }) {
    return execute(() async {
      await _localDataSource.deleteCategory(id: id, now: now);
      return unit;
    });
  }
}
