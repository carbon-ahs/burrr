import 'package:burrr/features/settings/data/datasources/entry_defaults_local_data_source.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(EntryDefaultsLocalDataSource, () {
    Future<EntryDefaultsLocalDataSource> buildDataSource(
      Map<String, Object> values,
    ) async {
      SharedPreferences.setMockInitialValues(values);
      final preferences = await SharedPreferences.getInstance();
      return EntryDefaultsLocalDataSource(preferences);
    }

    test('defaults to expense when nothing is saved', () async {
      final dataSource = await buildDataSource({});

      expect(dataSource.readDefaultEntryKind(), DefaultEntryKind.expense);
    });

    test('reads income when income was saved', () async {
      final dataSource = await buildDataSource({
        'settings.default_entry_kind': 'income',
      });

      expect(dataSource.readDefaultEntryKind(), DefaultEntryKind.income);
    });

    test('reads expense when expense was saved', () async {
      final dataSource = await buildDataSource({
        'settings.default_entry_kind': 'expense',
      });

      expect(dataSource.readDefaultEntryKind(), DefaultEntryKind.expense);
    });

    test('falls back to expense when the saved value is unknown', () async {
      final dataSource = await buildDataSource({
        'settings.default_entry_kind': 'other',
      });

      expect(dataSource.readDefaultEntryKind(), DefaultEntryKind.expense);
    });

    test('writes the preference so it can be read back', () async {
      final dataSource = await buildDataSource({});

      await dataSource.writeDefaultEntryKind(DefaultEntryKind.income);
      expect(dataSource.readDefaultEntryKind(), DefaultEntryKind.income);

      await dataSource.writeDefaultEntryKind(DefaultEntryKind.expense);
      expect(dataSource.readDefaultEntryKind(), DefaultEntryKind.expense);
    });
  });
}
