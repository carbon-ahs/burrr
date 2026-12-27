import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/repository/base_repository.dart';
import 'package:burrr/features/settings/data/datasources/entry_defaults_local_data_source.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:burrr/features/settings/domain/repositories/entry_defaults_repository.dart';
import 'package:dartz/dartz.dart';

class EntryDefaultsRepositoryImpl extends BaseRepository
    implements EntryDefaultsRepository {
  EntryDefaultsRepositoryImpl(this._localDataSource);

  final EntryDefaultsLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, DefaultEntryKind>> getDefaultEntryKind() {
    return execute(() async => _localDataSource.readDefaultEntryKind());
  }

  @override
  Future<Either<Failure, Unit>> setDefaultEntryKind(DefaultEntryKind kind) {
    return execute(() async {
      await _localDataSource.writeDefaultEntryKind(kind);
      return unit;
    });
  }
}
