import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:burrr/features/settings/domain/repositories/entry_defaults_repository.dart';
import 'package:dartz/dartz.dart';

/// Loads the saved default entry kind.
class GetDefaultEntryKind {
  const GetDefaultEntryKind(this._repository);

  final EntryDefaultsRepository _repository;

  Future<Either<Failure, DefaultEntryKind>> call() {
    return _repository.getDefaultEntryKind();
  }
}
