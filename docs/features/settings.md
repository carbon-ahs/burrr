# Feature walkthrough: settings and theme

This document explains the Settings tab, the dark/light mode switch, and the expense categories
entry point. The Settings screen is the third destination in the bottom navigation bar
(`/settings`). It contains an **Appearance** section with a **Dark mode** switch and an
**Expenses** section with an **Expense categories** tile.

---

## 1. What the user sees

1. Tapping **Settings** in the bottom navigation opens a screen titled **Settings**.
2. Under an **Appearance** heading there is a card with a **Dark mode** switch and a short
   description: "Switch between light and dark colours".
3. Turning the switch on applies the dark theme to the whole app immediately: dashboard,
   entries, settings, sheets, and the bottom navigation bar.
4. Turning it off returns to the light theme.
5. The choice is saved on the device with `SharedPreferences` (`settings.dark_mode`). The next
   time the app starts, it restores the saved theme; a first-time user starts in light mode.
6. If saving or loading the preference fails, the app keeps showing the current theme and does
   not crash.
7. Under an **Expenses** heading there is an **Expense categories** tile with the description
   "Add, rename, or delete categories". Tapping it pushes `/settings/expense-categories` (inside
   the Settings branch) to the category management screen described in
   `docs/features/expenses.md`.

---

## 2. The pieces and where they live

The feature follows the architecture in `docs/architecture.md`: presentation → domain ← data.

| File | Role |
| --- | --- |
| `lib/app/theme/app_theme.dart` | Builds light and dark `ThemeData` from one seed color using Material 3 `ColorScheme.fromSeed`. |
| `lib/app/app.dart` | Provides the app-wide `ThemeCubit` above `MaterialApp.router`, loads the saved theme on startup, and sets `theme`, `darkTheme`, and `themeMode`. |
| `lib/features/settings/domain/entities/app_theme_preference.dart` | Pure Dart enum: `light`, `dark`. |
| `lib/features/settings/domain/repositories/theme_repository.dart` | Contract returning `Either<Failure, ...>` for reading and saving the preference. |
| `lib/features/settings/domain/usecases/get_theme_preference.dart` | Loads the saved preference. |
| `lib/features/settings/domain/usecases/set_theme_preference.dart` | Saves the chosen preference. |
| `lib/features/settings/data/datasources/theme_local_data_source.dart` | Reads/writes the boolean `settings.dark_mode` key in `SharedPreferences`. |
| `lib/features/settings/data/repositories/theme_repository_impl.dart` | Wraps the data source with `BaseRepository.execute` so errors become `Failure`s. |
| `lib/features/settings/presentation/bloc/theme_state.dart` | `ThemeState` with `ThemeStatus` (`initial`, `ready`, `failure`), the preference, `isDark`, and optional `Failure`. |
| `lib/features/settings/presentation/bloc/theme_cubit.dart` | `loadTheme()` reads the saved preference; `setDarkMode(isDark:)` persists the new preference and emits ready or failure. |
| `lib/features/settings/presentation/pages/settings_page.dart` | Re-provides the app-wide `ThemeCubit` and hosts `SettingsView`. |
| `lib/features/settings/presentation/views/settings_view.dart` | Draws the Settings scaffold, Appearance section with the dark-mode `SwitchListTile`, and Expenses section with the category tile that navigates to `/settings/expense-categories`. |
| `lib/features/expense_categories/presentation/pages/expense_categories_page.dart` | Creates and provides `ExpenseCategoriesBloc` for the nested category route. |
| `lib/features/expense_categories/presentation/views/expense_categories_view.dart` | Category management screen (list/add/rename/delete); see `docs/features/expenses.md`. |
| `lib/app/router/app_router.dart` / `app_routes.dart` | Defines `AppRoutes.expenseCategories` and nests the category route under `/settings` in the Settings branch. |
| `lib/core/di/injection.dart` | Registers `SharedPreferences`, `ThemeLocalDataSource`, `ThemeRepository`, both use cases, and a `ThemeCubit` factory. |
| `lib/core/constants/app_strings.dart` | All Settings labels and descriptions. |

---

## 3. Flow 1 — app startup

```text
main()
  → configureDependencies()
      → SharedPreferences.getInstance()
      → registers theme data source, repository, use cases, ThemeCubit factory
  → runApp(BurrrApp)

BurrrApp
  → BlocProvider creates ThemeCubit from getIt and calls loadTheme()
      → GetThemePreference → ThemeRepositoryImpl → ThemeLocalDataSource
      → reads SharedPreferences bool "settings.dark_mode" (missing = light)
      → ThemeCubit emits ThemeState(status: ready, preference: light/dark)
  → BlocBuilder sets MaterialApp.router themeMode to ThemeMode.light or ThemeMode.dark
```

---

## 4. Flow 2 — toggling the switch

```text
User flips the Dark mode switch
  → SettingsView calls ThemeCubit.setDarkMode(isDark: value)
  → maps value to AppThemePreference.dark / light
  → SetThemePreference → ThemeRepositoryImpl → ThemeLocalDataSource
  → SharedPreferences.setBool("settings.dark_mode", isDark)
  → ThemeCubit emits ThemeState(status: ready, preference: newPreference)
  → BurrrApp's BlocBuilder rebuilds MaterialApp.router with the new theme
  → SettingsView's BlocBuilder updates the switch and icon
```

---

## 5. Edge cases

- SharedPreferences has no saved value → light mode is used and nothing is written until the user
  toggles the switch.
- A read or write error is turned into a `Failure` by `BaseRepository`; `ThemeCubit` reports it
  with `addError` and emits `ThemeStatus.failure` while keeping the previous preference.
- The `ThemeCubit` lives above the router, so the selected theme applies to every route and to
  the bottom navigation shell.

---

## 6. Tests

| Test | Coverage |
| --- | --- |
| `test/features/settings/domain/usecases/get_theme_preference_test.dart` | Returns the stored preference and passes failures through. |
| `test/features/settings/domain/usecases/set_theme_preference_test.dart` | Forwards the preference and passes failures through. |
| `test/features/settings/data/datasources/theme_local_data_source_test.dart` | Default light value, reading dark, and writing/reading back both values. |
| `test/features/settings/data/repositories/theme_repository_impl_test.dart` | Repository success and unexpected-error mapping for read and write. |
| `test/features/settings/presentation/bloc/theme_cubit_test.dart` | `blocTest` coverage for `loadTheme()` and `setDarkMode()` success and failure states. |
| `test/features/settings/presentation/views/settings_view_test.dart` | Renders light/dark switch states and verifies toggling calls the cubit; shows the Expenses section and verifies tapping the category tile navigates to `/settings/expense-categories`. |
| `test/features/expense_categories/...` | Category management bloc/view/data/use-case coverage; see `docs/features/expenses.md`. |
