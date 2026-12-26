import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/repository/base_repository.dart';
import 'package:burrr/features/home_widget/data/datasources/quick_add_widget_platform_data_source.dart';
import 'package:burrr/features/home_widget/domain/entities/quick_add_request.dart';
import 'package:burrr/features/home_widget/domain/repositories/quick_add_widget_repository.dart';
import 'package:dartz/dartz.dart';

class QuickAddWidgetRepositoryImpl extends BaseRepository
    implements QuickAddWidgetRepository {
  QuickAddWidgetRepositoryImpl(this._dataSource);

  final QuickAddWidgetPlatformDataSource _dataSource;

  @override
  Future<Either<Failure, QuickAddRequest?>> getPendingRequest() {
    return execute(_dataSource.getPendingRequest);
  }

  @override
  Future<Either<Failure, Unit>> completeSave({required bool success}) {
    return execute(() async {
      await _dataSource.completeSave(success: success);
      return unit;
    });
  }
}
