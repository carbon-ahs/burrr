import 'package:bloc/bloc.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:burrr/features/settings/domain/usecases/get_theme_preference.dart';
import 'package:burrr/features/settings/domain/usecases/set_theme_preference.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_state.dart';

/// Owns the user's theme preference and persists changes.
class ThemeCubit extends Cubit<ThemeState> {
  ThemeCubit({
    required GetThemePreference getThemePreference,
    required SetThemePreference setThemePreference,
  }) : _getThemePreference = getThemePreference,
       _setThemePreference = setThemePreference,
       super(const ThemeState());

  final GetThemePreference _getThemePreference;
  final SetThemePreference _setThemePreference;

  Future<void> loadTheme() async {
    final result = await _getThemePreference();
    result.fold(
      (failure) {
        addError(failure);
        emit(state.copyWith(status: ThemeStatus.failure, failure: failure));
      },
      (preference) {
        emit(
          state.copyWith(
            status: ThemeStatus.ready,
            preference: preference,
            failure: null,
          ),
        );
      },
    );
  }

  Future<void> setDarkMode({required bool isDark}) async {
    final preference = isDark
        ? AppThemePreference.dark
        : AppThemePreference.light;
    final result = await _setThemePreference(preference);
    result.fold(
      (failure) {
        addError(failure);
        emit(state.copyWith(status: ThemeStatus.failure, failure: failure));
      },
      (_) {
        emit(
          state.copyWith(
            status: ThemeStatus.ready,
            preference: preference,
            failure: null,
          ),
        );
      },
    );
  }
}
