import 'dart:async';

import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/repository/base_repository.dart';
import 'package:burrr/features/entries/data/datasources/entry_local_data_source.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';

class EntryRepositoryImpl extends BaseRepository implements EntryRepository {
  EntryRepositoryImpl(this._localDataSource);

  final EntryLocalDataSource _localDataSource;

  final StreamController<void> _changesController =
      StreamController<void>.broadcast();

  @override
  Stream<void> watchChanges() => _changesController.stream;

  @override
  Future<Either<Failure, Unit>> add(MoneyEntry entry) {
    return execute(() async {
      await _localDataSource.insertEntry(entry);

      _changesController.add(null);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> update(MoneyEntry entry) {
    return execute(() async {
      await _localDataSource.updateEntry(entry);

      _changesController.add(null);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> delete({
    required String id,
    required DateTime deletedAt,
  }) {
    return execute(() async {
      await _localDataSource.deleteEntry(id: id, deletedAt: deletedAt);

      _changesController.add(null);
      return unit;
    });
  }

  @override
  Future<Either<Failure, List<MoneyEntry>>> getAll() {
    return execute(_localDataSource.getAllEntries);
  }

  @override
  Future<Either<Failure, List<MoneyEntry>>> getRecent({required int limit}) {
    return execute(() => _localDataSource.getRecentEntries(limit: limit));
  }

  @override
  Future<Either<Failure, List<MoneyEntry>>> getInRange({
    required DateTime start,
    required DateTime end,
  }) {
    return execute(
      () => _localDataSource.getEntriesInRange(start: start, end: end),
    );
  }
}
