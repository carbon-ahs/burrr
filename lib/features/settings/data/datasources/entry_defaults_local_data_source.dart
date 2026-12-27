import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reads and writes the default entry kind in [SharedPreferences].
class EntryDefaultsLocalDataSource {
  const EntryDefaultsLocalDataSource(this._preferences);

  static const String _defaultEntryKindKey = 'settings.default_entry_kind';

  final SharedPreferences _preferences;

  DefaultEntryKind readDefaultEntryKind() {
    final saved = _preferences.getString(_defaultEntryKindKey);
    return saved == 'income'
        ? DefaultEntryKind.income
        : DefaultEntryKind.expense;
  }

  Future<void> writeDefaultEntryKind(DefaultEntryKind kind) async {
    final saved = await _preferences.setString(
      _defaultEntryKindKey,
      switch (kind) {
        DefaultEntryKind.income => 'income',
        DefaultEntryKind.expense => 'expense',
      },
    );
    if (!saved) {
      throw StateError('Failed to save default entry kind');
    }
  }
}
