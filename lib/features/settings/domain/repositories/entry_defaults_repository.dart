import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:dartz/dartz.dart';

/// Reads and saves the default kind for new entries.
abstract class EntryDefaultsRepository {
  Future<Either<Failure, DefaultEntryKind>> getDefaultEntryKind();

  Future<Either<Failure, Unit>> setDefaultEntryKind(DefaultEntryKind kind);
}
