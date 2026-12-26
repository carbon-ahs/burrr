import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:dartz/dartz.dart';

/// Reads and saves the user's chosen theme.
abstract class ThemeRepository {
  Future<Either<Failure, AppThemePreference>> getThemePreference();

  Future<Either<Failure, Unit>> setThemePreference(
    AppThemePreference preference,
  );
}
