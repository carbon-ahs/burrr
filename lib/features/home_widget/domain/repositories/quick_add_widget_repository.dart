import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/home_widget/domain/entities/quick_add_request.dart';
import 'package:dartz/dartz.dart';

/// Bridge between the quick-add widget background isolate and Android.
abstract class QuickAddWidgetRepository {
  /// The save request waiting for this background run, or `null` if none.
  Future<Either<Failure, QuickAddRequest?>> getPendingRequest();

  /// Reports the save outcome so the widget can show success or failure.
  Future<Either<Failure, Unit>> completeSave({required bool success});
}
