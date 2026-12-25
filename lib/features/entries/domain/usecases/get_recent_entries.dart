import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';

/// Returns the most recent active entries.
class GetRecentEntries {
  const GetRecentEntries(this._repository);

  final EntryRepository _repository;

  Future<Either<Failure, List<IncomeEntry>>> call({required int limit}) {
    if (limit <= 0) {
      return Future.value(const Right([]));
    }
    return _repository.getRecent(limit: limit);
  }
}
