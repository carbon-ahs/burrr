import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:dartz/dartz.dart';

/// Contract for storing and reading income entries.
abstract class EntryRepository {
  /// Persists a new [entry] and records it in the sync outbox.
  Future<Either<Failure, Unit>> add(IncomeEntry entry);
}
