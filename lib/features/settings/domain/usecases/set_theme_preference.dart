import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:burrr/features/settings/domain/repositories/theme_repository.dart';
import 'package:dartz/dartz.dart';

/// Saves the chosen theme preference.
class SetThemePreference {
  const SetThemePreference(this._repository);

  final ThemeRepository _repository;

  Future<Either<Failure, Unit>> call(AppThemePreference preference) {
    return _repository.setThemePreference(preference);
  }
}
