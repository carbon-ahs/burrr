import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:dartz/dartz.dart';

/// Contract for storing and reading income and expense entries.
abstract class EntryRepository {
  /// Persists a new [entry] and records it in the sync outbox.
  Future<Either<Failure, Unit>> add(MoneyEntry entry);

  /// Updates an active [entry] and records it in the sync outbox.
  Future<Either<Failure, Unit>> update(MoneyEntry entry);

  /// Soft-deletes the entry [id] and records it in the sync outbox.
  Future<Either<Failure, Unit>> delete({
    required String id,
    required DateTime deletedAt,
  });

  /// All active entries, newest first.
  Future<Either<Failure, List<MoneyEntry>>> getAll();

  /// Up to [limit] active entries, newest first.
  Future<Either<Failure, List<MoneyEntry>>> getRecent({required int limit});

  /// Active entries with `start <= occurredAt < end`, oldest first.
  Future<Either<Failure, List<MoneyEntry>>> getInRange({
    required DateTime start,
    required DateTime end,
  });

  /// Notifies when an entry is added, updated, or deleted.
  Stream<void> watchChanges();
}
