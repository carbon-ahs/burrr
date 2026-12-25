import 'package:equatable/equatable.dart';

/// Domain-level error returned inside `Either<Failure, T>`.
///
/// [message] is a developer-facing description. Presentation code maps a
/// [Failure] type to text from [AppStrings], not to this message.
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object> get props => [message];
}

final class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

final class CsvFailure extends Failure {
  const CsvFailure(super.message);
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message);
}
