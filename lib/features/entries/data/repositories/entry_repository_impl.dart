import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/repository/base_repository.dart';
import 'package:burrr/features/entries/data/datasources/entry_local_data_source.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';

class EntryRepositoryImpl extends BaseRepository implements EntryRepository {
  EntryRepositoryImpl(this._localDataSource);

  final EntryLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, Unit>> add(IncomeEntry entry) {
    return execute(() async {
      await _localDataSource.insertEntry(entry);
      return unit;
    });
  }

  @override
  Future<Either<Failure, List<IncomeEntry>>> getAll() {
    return execute(_localDataSource.getAllEntries);
  }

  @override
  Future<Either<Failure, List<IncomeEntry>>> getRecent({required int limit}) {
    return execute(() => _localDataSource.getRecentEntries(limit: limit));
  }

  @override
  Future<Either<Failure, List<IncomeEntry>>> getInRange({
    required DateTime start,
    required DateTime end,
  }) {
    return execute(
      () => _localDataSource.getEntriesInRange(start: start, end: end),
    );
  }
}
