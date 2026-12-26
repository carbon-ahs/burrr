import 'package:burrr/core/error/failures.dart';
import 'package:burrr/core/repository/base_repository.dart';
import 'package:burrr/features/settings/data/datasources/theme_local_data_source.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:burrr/features/settings/domain/repositories/theme_repository.dart';
import 'package:dartz/dartz.dart';

class ThemeRepositoryImpl extends BaseRepository implements ThemeRepository {
  ThemeRepositoryImpl(this._localDataSource);

  final ThemeLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, AppThemePreference>> getThemePreference() {
    return execute(() async => _localDataSource.readThemePreference());
  }

  @override
  Future<Either<Failure, Unit>> setThemePreference(
    AppThemePreference preference,
  ) {
    return execute(() async {
      await _localDataSource.writeThemePreference(preference);
      return unit;
    });
  }
}
