import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';

/// Returns every active entry, newest first.
class GetAllEntries {
  const GetAllEntries(this._repository);

  final EntryRepository _repository;

  Future<Either<Failure, List<IncomeEntry>>> call() {
    return _repository.getAll();
  }
}
