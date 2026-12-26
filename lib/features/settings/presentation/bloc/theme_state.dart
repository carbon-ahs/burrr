import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:equatable/equatable.dart';

enum ThemeStatus { initial, ready, failure }

/// State of the theme preference.
class ThemeState extends Equatable {
  const ThemeState({
    this.status = ThemeStatus.initial,
    this.preference = AppThemePreference.light,
    this.failure,
  });

  final ThemeStatus status;
  final AppThemePreference preference;
  final Failure? failure;

  bool get isDark => preference == AppThemePreference.dark;

  static const Object _unset = Object();

  ThemeState copyWith({
    ThemeStatus? status,
    AppThemePreference? preference,
    Object? failure = _unset,
  }) {
    return ThemeState(
      status: status ?? this.status,
      preference: preference ?? this.preference,
      failure: identical(failure, _unset) ? this.failure : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [status, preference, failure];
}
