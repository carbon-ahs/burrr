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
}
