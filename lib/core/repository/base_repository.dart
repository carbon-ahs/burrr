import 'package:dartz/dartz.dart';

import '../error/exceptions.dart';
import '../error/failures.dart';

/// Shared error boundary for repository implementations.
///
/// Runs a data operation and turns thrown exceptions into a [Failure] on the
/// left side of an `Either`. Successful values go to the right side.
abstract class BaseRepository {
  Future<Either<Failure, T>> execute<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on AppException catch (exception) {
      return Left(_toFailure(exception));
    } catch (error) {
      return Left(UnexpectedFailure(error.toString()));
    }
  }

  Failure _toFailure(AppException exception) {
    return switch (exception) {
      DatabaseException(:final message) => DatabaseFailure(message),
      ValidationException(:final message) => ValidationFailure(message),
      CsvException(:final message) => CsvFailure(message),
      CategoryInUseException(:final entryCount) => CategoryInUseFailure(
        entryCount,
      ),
      EntryNotFoundException(:final message) => EntryNotFoundFailure(message),
      WidgetBridgeException(:final message) => UnexpectedFailure(message),
    };
  }
}
