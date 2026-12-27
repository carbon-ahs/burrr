import '../repositories/entry_repository.dart';

/// Watches for changes to income and expense entries.
class WatchEntryChanges {
  const WatchEntryChanges(this._repository);

  final EntryRepository _repository;

  Stream<void> call() {
    return _repository.watchChanges();
  }
}
