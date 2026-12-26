/// Low-level exceptions thrown by data sources.
///
/// The data layer catches these and maps them to [Failure]s through
/// [BaseRepository.execute].
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

final class DatabaseException extends AppException {
  const DatabaseException(super.message);
}

final class ValidationException extends AppException {
  const ValidationException(super.message);
}

final class CsvException extends AppException {
  const CsvException(super.message);
}

/// Thrown when the quick-add widget platform bridge fails or replies with
/// unexpected data.
final class WidgetBridgeException extends AppException {
  const WidgetBridgeException(super.message);
}
