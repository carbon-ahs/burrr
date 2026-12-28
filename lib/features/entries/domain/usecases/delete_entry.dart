import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';

/// Deletes an entry using the current time for its sync outbox row.
class DeleteEntry {
  DeleteEntry(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final EntryRepository _repository;
  final DateTime Function() _clock;

  Future<Either<Failure, Unit>> call({required String id}) {
    return _repository.delete(id: id, deletedAt: _clock());
  }
}
