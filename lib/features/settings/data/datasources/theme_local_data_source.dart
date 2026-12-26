import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reads and writes the theme preference in [SharedPreferences].
class ThemeLocalDataSource {
  const ThemeLocalDataSource(this._preferences);

  static const String _darkModeKey = 'settings.dark_mode';

  final SharedPreferences _preferences;

  AppThemePreference readThemePreference() {
    final isDark = _preferences.getBool(_darkModeKey) ?? false;
    return isDark ? AppThemePreference.dark : AppThemePreference.light;
  }

  Future<void> writeThemePreference(AppThemePreference preference) async {
    final saved = await _preferences.setBool(
      _darkModeKey,
      preference == AppThemePreference.dark,
    );
    if (!saved) {
      throw StateError('Failed to save theme preference');
    }
  }
}
