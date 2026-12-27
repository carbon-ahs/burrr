import 'package:burrr/core/error/exceptions.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/repository/base_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestRepository extends BaseRepository {
  Future<Either<Failure, int>> run(Future<int> Function() action) {
    return execute(action);
  }
}

void main() {
  group(BaseRepository, () {
    late _TestRepository repository;

    setUp(() {
      repository = _TestRepository();
    });

    test('returns Right when the action succeeds', () async {
      final result = await repository.run(() async => 42);

      expect(result, const Right<Failure, int>(42));
    });

    test('maps DatabaseException to DatabaseFailure', () async {
      final result = await repository.run(
        () async => throw const DatabaseException('disk error'),
      );

      expect(result, const Left<Failure, int>(DatabaseFailure('disk error')));
    });

    test('maps ValidationException to ValidationFailure', () async {
      final result = await repository.run(
        () async => throw const ValidationException('invalid amount'),
      );

      expect(
        result,
        const Left<Failure, int>(ValidationFailure('invalid amount')),
      );
    });

    test('maps CsvException to CsvFailure', () async {
      final result = await repository.run(
        () async => throw const CsvException('bad header'),
      );

      expect(result, const Left<Failure, int>(CsvFailure('bad header')));
    });

    test(
      'maps CategoryInUseException to CategoryInUseFailure with count',
      () async {
        final result = await repository.run(
          () async => throw const CategoryInUseException(3),
        );

        expect(result, const Left<Failure, int>(CategoryInUseFailure(3)));
      },
    );

    test('maps EntryNotFoundException to EntryNotFoundFailure', () async {
      final result = await repository.run(
        () async => throw const EntryNotFoundException('missing'),
      );

      expect(result, const Left<Failure, int>(EntryNotFoundFailure('missing')));
    });

    test('maps WidgetBridgeException to UnexpectedFailure', () async {
      final result = await repository.run(
        () async => throw const WidgetBridgeException('bridge down'),
      );

      expect(
        result,
        const Left<Failure, int>(UnexpectedFailure('bridge down')),
      );
    });

    test('maps unknown errors to UnexpectedFailure', () async {
      final result = await repository.run(() async => throw StateError('boom'));

      expect(
        result,
        isA<Left<Failure, int>>().having(
          (left) => left.value,
          'failure',
          isA<UnexpectedFailure>().having(
            (failure) => failure.message,
            'message',
            contains('boom'),
          ),
        ),
      );
    });
  });
}
