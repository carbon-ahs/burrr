import 'package:burrr/features/settings/data/datasources/theme_local_data_source.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(ThemeLocalDataSource, () {
    test('defaults to light when nothing is saved', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final dataSource = ThemeLocalDataSource(preferences);

      expect(dataSource.readThemePreference(), AppThemePreference.light);
    });

    test('reads dark when dark mode was saved', () async {
      SharedPreferences.setMockInitialValues({'settings.dark_mode': true});
      final preferences = await SharedPreferences.getInstance();
      final dataSource = ThemeLocalDataSource(preferences);

      expect(dataSource.readThemePreference(), AppThemePreference.dark);
    });

    test('writes the preference so it can be read back', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final dataSource = ThemeLocalDataSource(preferences);

      await dataSource.writeThemePreference(AppThemePreference.dark);
      expect(dataSource.readThemePreference(), AppThemePreference.dark);

      await dataSource.writeThemePreference(AppThemePreference.light);
      expect(dataSource.readThemePreference(), AppThemePreference.light);
    });
  });
}
