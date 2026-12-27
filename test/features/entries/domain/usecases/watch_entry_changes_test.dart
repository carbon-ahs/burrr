import 'dart:async';

import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:burrr/features/entries/domain/usecases/watch_entry_changes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryRepository extends Mock implements EntryRepository {}

void main() {
  group(WatchEntryChanges, () {
    late _MockEntryRepository repository;

    setUp(() {
      repository = _MockEntryRepository();
    });

    test('returns the repository change stream', () async {
      final changesController = StreamController<void>.broadcast();
      addTearDown(changesController.close);
      when(
        () => repository.watchChanges(),
      ).thenAnswer((_) => changesController.stream);
      final changes = <void>[];
      final subscription = WatchEntryChanges(repository)().listen(changes.add);
      addTearDown(subscription.cancel);

      changesController.add(null);
      await Future<void>.delayed(Duration.zero);

      expect(changes, hasLength(1));
      verify(() => repository.watchChanges()).called(1);
    });
  });
}
