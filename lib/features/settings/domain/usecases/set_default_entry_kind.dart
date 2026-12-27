import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:burrr/features/settings/domain/repositories/entry_defaults_repository.dart';
import 'package:dartz/dartz.dart';

/// Saves the chosen default entry kind.
class SetDefaultEntryKind {
  const SetDefaultEntryKind(this._repository);

  final EntryDefaultsRepository _repository;

  Future<Either<Failure, Unit>> call(DefaultEntryKind kind) {
    return _repository.setDefaultEntryKind(kind);
  }
}
