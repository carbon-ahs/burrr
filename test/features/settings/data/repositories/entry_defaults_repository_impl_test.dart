import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/data/datasources/entry_defaults_local_data_source.dart';
import 'package:burrr/features/settings/data/repositories/entry_defaults_repository_impl.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntryDefaultsLocalDataSource extends Mock
    implements EntryDefaultsLocalDataSource {}

void main() {
  group(EntryDefaultsRepositoryImpl, () {
    late _MockEntryDefaultsLocalDataSource localDataSource;

    setUp(() {
      localDataSource = _MockEntryDefaultsLocalDataSource();
    });

    test('returns the stored default entry kind', () async {
      when(
        () => localDataSource.readDefaultEntryKind(),
      ).thenReturn(DefaultEntryKind.income);

      final result = await EntryDefaultsRepositoryImpl(
        localDataSource,
      ).getDefaultEntryKind();

      expect(
        result,
        const Right<Failure, DefaultEntryKind>(DefaultEntryKind.income),
      );
    });

    test('maps unexpected read errors to UnexpectedFailure', () async {
      when(
        () => localDataSource.readDefaultEntryKind(),
      ).thenThrow(StateError('oops'));

      final result = await EntryDefaultsRepositoryImpl(
        localDataSource,
      ).getDefaultEntryKind();

      expect(
        result,
        isA<Left<Failure, DefaultEntryKind>>().having(
          (left) => left.value,
          'failure',
          isA<UnexpectedFailure>(),
        ),
      );
    });

    test('writes the default entry kind and returns unit', () async {
      when(
        () => localDataSource.writeDefaultEntryKind(DefaultEntryKind.income),
      ).thenAnswer((_) async {});

      final result = await EntryDefaultsRepositoryImpl(
        localDataSource,
      ).setDefaultEntryKind(DefaultEntryKind.income);

      expect(result, const Right<Failure, Unit>(unit));
      verify(
        () => localDataSource.writeDefaultEntryKind(DefaultEntryKind.income),
      ).called(1);
    });

    test('maps unexpected write errors to UnexpectedFailure', () async {
      when(
        () => localDataSource.writeDefaultEntryKind(DefaultEntryKind.expense),
      ).thenThrow(StateError('oops'));

      final result = await EntryDefaultsRepositoryImpl(
        localDataSource,
      ).setDefaultEntryKind(DefaultEntryKind.expense);

      expect(
        result,
        isA<Left<Failure, Unit>>().having(
          (left) => left.value,
          'failure',
          isA<UnexpectedFailure>(),
        ),
      );
    });
  });
}
