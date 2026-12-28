import 'dart:io';

import 'package:burrr/core/database/app_database.dart';
import 'package:burrr/core/database/database_backup.dart';
import 'package:burrr/core/database/database_migrations.dart';
import 'package:burrr/features/dashboard/domain/usecases/get_last_seven_days_summary.dart';
import 'package:burrr/features/entries/data/datasources/entry_local_data_source.dart';
import 'package:burrr/features/entries/data/repositories/entry_repository_impl.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/entries/domain/usecases/delete_entry.dart';
import 'package:burrr/features/entries/domain/usecases/filter_entries.dart';
import 'package:burrr/features/entries/domain/usecases/get_all_entries.dart';
import 'package:burrr/features/entries/domain/usecases/get_recent_entries.dart';
import 'package:burrr/features/entries/domain/usecases/sort_entries.dart';
import 'package:burrr/features/entries/domain/usecases/update_entry.dart';
import 'package:burrr/features/expense_categories/data/datasources/expense_category_local_data_source.dart';
import 'package:burrr/features/expense_categories/data/repositories/expense_category_repository_impl.dart';
import 'package:burrr/features/expense_categories/domain/repositories/expense_category_repository.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/delete_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:burrr/features/expense_categories/domain/usecases/rename_expense_category.dart';
import 'package:burrr/features/home_widget/data/datasources/quick_add_widget_platform_data_source.dart';
import 'package:burrr/features/home_widget/data/repositories/quick_add_widget_repository_impl.dart';
import 'package:burrr/features/home_widget/domain/repositories/quick_add_widget_repository.dart';
import 'package:burrr/features/home_widget/domain/usecases/add_quick_entry.dart';
import 'package:burrr/features/home_widget/presentation/quick_add_widget_background_handler.dart';
import 'package:burrr/features/settings/data/datasources/entry_defaults_local_data_source.dart';
import 'package:burrr/features/settings/data/datasources/theme_local_data_source.dart';
import 'package:burrr/features/settings/data/repositories/entry_defaults_repository_impl.dart';
import 'package:burrr/features/settings/data/repositories/theme_repository_impl.dart';
import 'package:burrr/features/settings/domain/repositories/entry_defaults_repository.dart';
import 'package:burrr/features/settings/domain/repositories/theme_repository.dart';
import 'package:burrr/features/settings/domain/usecases/get_default_entry_kind.dart';
import 'package:burrr/features/settings/domain/usecases/get_theme_preference.dart';
import 'package:burrr/features/settings/domain/usecases/set_default_entry_kind.dart';
import 'package:burrr/features/settings/domain/usecases/set_theme_preference.dart';
import 'package:burrr/features/settings/presentation/bloc/default_entry_kind_cubit.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:get_it/get_it.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

import '../../features/entries/domain/usecases/watch_entry_changes.dart';

final GetIt getIt = GetIt.instance;

/// Registers app-wide dependencies.
///
/// Call once from `main` after `WidgetsFlutterBinding.ensureInitialized()`.
Future<void> configureDependencies() async {
  if (getIt.isRegistered<AppDatabase>()) {
    return;
  }

  final databasesDirectory = await sqflite.getDatabasesPath();
  final preferences = await SharedPreferences.getInstance();

  getIt.registerSingleton<SharedPreferences>(preferences);

  getIt.registerLazySingleton<AppDatabase>(
    () => AppDatabase(
      databaseFactory: sqflite.databaseFactory,
      databasePath: p.join(databasesDirectory, 'burrr.db'),
      backup: DatabaseBackup(
        backupDirectory: Directory(p.join(databasesDirectory, 'backups')),
      ),
      migrations: DatabaseMigrations.standard,
    ),
  );

  getIt.registerLazySingleton<EntryLocalDataSource>(
    () => EntryLocalDataSource(getIt<AppDatabase>()),
  );

  getIt.registerLazySingleton<EntryRepository>(
    () => EntryRepositoryImpl(getIt<EntryLocalDataSource>()),
  );

  getIt.registerLazySingleton<AddEntry>(
    () => AddEntry(getIt<EntryRepository>()),
  );

  getIt.registerLazySingleton<UpdateEntry>(
    () => UpdateEntry(getIt<EntryRepository>()),
  );

  getIt.registerLazySingleton<DeleteEntry>(
    () => DeleteEntry(getIt<EntryRepository>()),
  );

  getIt.registerLazySingleton<GetRecentEntries>(
    () => GetRecentEntries(getIt<EntryRepository>()),
  );

  getIt.registerLazySingleton<GetAllEntries>(
    () => GetAllEntries(getIt<EntryRepository>()),
  );

  getIt.registerLazySingleton<FilterEntries>(() => const FilterEntries());
  getIt.registerLazySingleton<SortEntries>(() => const SortEntries());

  getIt.registerLazySingleton<GetLastSevenDaysSummary>(
    () => GetLastSevenDaysSummary(getIt<EntryRepository>()),
  );

  getIt.registerLazySingleton<ExpenseCategoryLocalDataSource>(
    () => ExpenseCategoryLocalDataSource(getIt<AppDatabase>()),
  );

  getIt.registerLazySingleton<ExpenseCategoryRepository>(
    () =>
        ExpenseCategoryRepositoryImpl(getIt<ExpenseCategoryLocalDataSource>()),
  );

  getIt.registerLazySingleton<GetExpenseCategories>(
    () => GetExpenseCategories(getIt<ExpenseCategoryRepository>()),
  );

  getIt.registerLazySingleton<AddExpenseCategory>(
    () => AddExpenseCategory(getIt<ExpenseCategoryRepository>()),
  );

  getIt.registerLazySingleton<RenameExpenseCategory>(
    () => RenameExpenseCategory(getIt<ExpenseCategoryRepository>()),
  );

  getIt.registerLazySingleton<DeleteExpenseCategory>(
    () => DeleteExpenseCategory(getIt<ExpenseCategoryRepository>()),
  );

  getIt.registerLazySingleton<AddQuickEntry>(
    () => AddQuickEntry(getIt<AddEntry>()),
  );

  getIt.registerLazySingleton<QuickAddWidgetPlatformDataSource>(
    QuickAddWidgetPlatformDataSource.new,
  );

  getIt.registerLazySingleton<QuickAddWidgetRepository>(
    () =>
        QuickAddWidgetRepositoryImpl(getIt<QuickAddWidgetPlatformDataSource>()),
  );

  getIt.registerLazySingleton<QuickAddWidgetBackgroundHandler>(
    () => QuickAddWidgetBackgroundHandler(
      repository: getIt<QuickAddWidgetRepository>(),
      addQuickEntry: getIt<AddQuickEntry>(),
    ),
  );

  getIt.registerLazySingleton<ThemeLocalDataSource>(
    () => ThemeLocalDataSource(getIt<SharedPreferences>()),
  );

  getIt.registerLazySingleton<ThemeRepository>(
    () => ThemeRepositoryImpl(getIt<ThemeLocalDataSource>()),
  );

  getIt.registerLazySingleton<GetThemePreference>(
    () => GetThemePreference(getIt<ThemeRepository>()),
  );

  getIt.registerLazySingleton<SetThemePreference>(
    () => SetThemePreference(getIt<ThemeRepository>()),
  );

  getIt.registerFactory<ThemeCubit>(
    () => ThemeCubit(
      getThemePreference: getIt<GetThemePreference>(),
      setThemePreference: getIt<SetThemePreference>(),
    ),
  );

  getIt.registerLazySingleton<EntryDefaultsLocalDataSource>(
    () => EntryDefaultsLocalDataSource(getIt<SharedPreferences>()),
  );

  getIt.registerLazySingleton<EntryDefaultsRepository>(
    () => EntryDefaultsRepositoryImpl(getIt<EntryDefaultsLocalDataSource>()),
  );

  getIt.registerLazySingleton<GetDefaultEntryKind>(
    () => GetDefaultEntryKind(getIt<EntryDefaultsRepository>()),
  );

  getIt.registerLazySingleton<SetDefaultEntryKind>(
    () => SetDefaultEntryKind(getIt<EntryDefaultsRepository>()),
  );

  getIt.registerFactory<DefaultEntryKindCubit>(
    () => DefaultEntryKindCubit(
      getDefaultEntryKind: getIt<GetDefaultEntryKind>(),
      setDefaultEntryKind: getIt<SetDefaultEntryKind>(),
    ),
  );

  getIt.registerLazySingleton<WatchEntryChanges>(
    () => WatchEntryChanges(getIt<EntryRepository>()),
  );
}
