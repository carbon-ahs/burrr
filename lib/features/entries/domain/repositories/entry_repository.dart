import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:dartz/dartz.dart';

/// Contract for storing and reading income entries.
abstract class EntryRepository {
  /// Persists a new [entry] and records it in the sync outbox.
  Future<Either<Failure, Unit>> add(IncomeEntry entry);

  /// All active entries, newest first.
  Future<Either<Failure, List<IncomeEntry>>> getAll();

  /// Up to [limit] active entries, newest first.
  Future<Either<Failure, List<IncomeEntry>>> getRecent({required int limit});

  /// Active entries with `start <= occurredAt < end`, oldest first.
  Future<Either<Failure, List<IncomeEntry>>> getInRange({
    required DateTime start,
    required DateTime end,
  });
}
