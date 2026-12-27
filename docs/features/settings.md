# Feature walkthrough: settings, theme, and default entry type

This document explains the Settings tab, the dark/light mode switch, the default entry type
control, and the expense categories entry point. The Settings screen is the third destination in
the bottom navigation bar (`/settings`). It contains an **Appearance** section with a **Dark
mode** switch, an **Entry form** section with an **Income / Expense** default entry type
segmented control, and an **Expenses** section with an **Expense categories** tile.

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
7. Under an **Entry form** heading there is a card titled **Default entry type** with the
   description "Preselected when adding a new entry" and an **Income / Expense** segmented
   control. A first-time user starts with **Expense** selected.
8. Selecting **Income** or **Expense** saves the choice in `SharedPreferences`
   (`settings.default_entry_kind` as `'income'` or `'expense'`) and updates the selected segment
   immediately.
9. The next time the user taps **+** on the dashboard, the new-entry form uses that saved default:
   Expense opens the sheet at regular height with **Others** selected and no quick-amount chips;
   Income opens the sheet at half height, with dragging up revealing the keypad and quick-amount
   chips shown. Editing an existing entry ignores this preference. The Android home-screen
   quick-add widget is unchanged and does not use this setting. See `docs/features/add-entry-flow.md`.
10. If loading or saving the default entry type fails, the screen keeps the current selection and
    does not crash; a stored value that is missing or unrecognized falls back to Expense.
11. Under an **Expenses** heading there is an **Expense categories** tile with the description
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
| `lib/features/settings/domain/entities/default_entry_kind.dart` | Pure Dart enum: `income`, `expense`. Kept separate from entries `EntryKind` so settings domain does not depend on another feature's presentation or data. |
| `lib/features/settings/domain/repositories/entry_defaults_repository.dart` | Contract returning `Either<Failure, ...>` for reading and saving the default entry kind. |
| `lib/features/settings/domain/usecases/get_default_entry_kind.dart` | Loads the saved default entry kind. |
| `lib/features/settings/domain/usecases/set_default_entry_kind.dart` | Saves the chosen default entry kind. |
| `lib/features/settings/data/datasources/entry_defaults_local_data_source.dart` | Reads/writes the string `settings.default_entry_kind` (`'income'` / `'expense'`) in `SharedPreferences`; missing or unknown values read as Expense. |
| `lib/features/settings/data/repositories/entry_defaults_repository_impl.dart` | Wraps the data source with `BaseRepository.execute` so errors become `Failure`s. |
| `lib/features/settings/presentation/bloc/default_entry_kind_state.dart` | `DefaultEntryKindState` with `DefaultEntryKindStatus` (`initial`, `ready`, `failure`), the default kind (starts Expense), and optional `Failure`. |
| `lib/features/settings/presentation/bloc/default_entry_kind_cubit.dart` | `loadDefaultKind()` reads the saved preference; `setDefaultKind(kind)` persists the selection and emits ready or failure. |
| `lib/features/settings/presentation/pages/settings_page.dart` | Re-provides the app-wide `ThemeCubit`, creates a per-screen `DefaultEntryKindCubit` from `get_it`, starts `loadDefaultKind()`, and hosts `SettingsView`. |
| `lib/features/settings/presentation/views/settings_view.dart` | Draws the Settings scaffold: Appearance section with dark-mode `SwitchListTile`, Entry form section with default entry type `SegmentedButton`, and Expenses section with the category tile navigating to `/settings/expense-categories`. |
| `lib/features/expense_categories/presentation/pages/expense_categories_page.dart` | Creates and provides `ExpenseCategoriesBloc` for the nested category route. |
| `lib/features/expense_categories/presentation/views/expense_categories_view.dart` | Category management screen (list/add/rename/delete); see `docs/features/expenses.md`. |
| `lib/app/router/app_router.dart` / `app_routes.dart` | Defines `AppRoutes.expenseCategories` and nests the category route under `/settings` in the Settings branch. |
| `lib/core/di/injection.dart` | Registers `SharedPreferences`, theme and entry-default data sources, repositories, all four use cases, `ThemeCubit` factory, and `DefaultEntryKindCubit` factory. |
| `lib/core/constants/app_strings.dart` | All Settings labels and descriptions. |

---

## 3. Flow 1 — app startup

```text
main()
  → configureDependencies()
      → SharedPreferences.getInstance()
      → registers theme and entry-defaults data sources, repositories, use cases,
        ThemeCubit and DefaultEntryKindCubit factories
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

## 5. Flow 3 — loading and changing the default entry type

```text
SettingsPage builds
  → providers: app-wide ThemeCubit + new DefaultEntryKindCubit from get_it factory
  → unawaited(cubit.loadDefaultKind())
      → GetDefaultEntryKind → EntryDefaultsRepositoryImpl
      → EntryDefaultsLocalDataSource
      → SharedPreferences.getString("settings.default_entry_kind")
         missing, "expense", or unknown → DefaultEntryKind.expense
         "income" → DefaultEntryKind.income
      → DefaultEntryKindCubit emits DefaultEntryKindState(status: ready, kind: ...)
  → SettingsView's _DefaultEntryKindCard shows the selected segment

User taps Income or Expense in the segmented button
  → SettingsView calls DefaultEntryKindCubit.setDefaultKind(kind)
  → SetDefaultEntryKind → EntryDefaultsRepositoryImpl
  → EntryDefaultsLocalDataSource writes "income" or "expense"
  → DefaultEntryKindCubit emits DefaultEntryKindState(status: ready, kind: selected)
  → segmented button updates to the new selection

User later taps the dashboard "+" FAB
  → showEntryFormSheet(context) reads GetDefaultEntryKind (new entries only)
  → maps settings DefaultEntryKind to entries EntryKind in presentation
  → EntryFormSheet creates EntryFormBloc(defaultKind: ...)
  → income default: half-height draggable sheet; expense default: regular-height sheet
```

---

## 6. Edge cases

- SharedPreferences has no saved theme value → light mode is used and nothing is written until
  the user toggles the switch.
- A theme read or write error is turned into a `Failure` by `BaseRepository`; `ThemeCubit`
  reports it with `addError` and emits `ThemeStatus.failure` while keeping the previous
  preference.
- The `ThemeCubit` lives above the router, so the selected theme applies to every route and to
  the bottom navigation shell.
- No saved default entry kind → Expense is used and nothing is written until the user changes the
  segmented button.
- A saved default entry kind that is neither `'income'` nor `'expense'` → Expense is used.
- A default entry kind read or write error is turned into a `Failure` by `BaseRepository`;
  `DefaultEntryKindCubit` reports it with `addError` and emits `DefaultEntryKindStatus.failure`
  while keeping the previous kind, so the Settings screen stays usable.
- `DefaultEntryKindCubit` is created per Settings screen visit from a factory, not kept as a
  global singleton; each visit reloads the stored value. `EntryFormSheet` reads the preference
  fresh each time a new-entry sheet opens.
- Edit-entry sheets ignore the default entry kind and never query it; the Android home-screen
  quick-add widget is unaffected.

---

## 7. Tests

| Test | Coverage |
| --- | --- |
| `test/features/settings/domain/usecases/get_theme_preference_test.dart` | Returns the stored preference and passes failures through. |
| `test/features/settings/domain/usecases/set_theme_preference_test.dart` | Forwards the preference and passes failures through. |
| `test/features/settings/data/datasources/theme_local_data_source_test.dart` | Default light value, reading dark, and writing/reading back both values. |
| `test/features/settings/data/repositories/theme_repository_impl_test.dart` | Repository success and unexpected-error mapping for read and write. |
| `test/features/settings/presentation/bloc/theme_cubit_test.dart` | `blocTest` coverage for `loadTheme()` and `setDarkMode()` success and failure states. |
| `test/features/settings/domain/usecases/get_default_entry_kind_test.dart` | Returns the saved default entry kind and passes failures through. |
| `test/features/settings/domain/usecases/set_default_entry_kind_test.dart` | Forwards the kind to the repository and passes failures through. |
| `test/features/settings/data/datasources/entry_defaults_local_data_source_test.dart` | Defaults to Expense when missing; reads/writes income and expense; falls back to Expense for unknown stored values. |
| `test/features/settings/data/repositories/entry_defaults_repository_impl_test.dart` | Repository success and unexpected-error mapping for read and write. |
| `test/features/settings/presentation/bloc/default_entry_kind_cubit_test.dart` | `blocTest` coverage for `loadDefaultKind()` and `setDefaultKind()` success and failure states. |
| `test/features/settings/presentation/views/settings_view_test.dart` | Renders light/dark switch states and toggling calls the cubit; renders the default entry type with Expense selected by default; selecting Income/Expense calls the cubit; shows the Expenses section and verifies tapping the category tile navigates to `/settings/expense-categories`. |
| `test/features/entries/presentation/pages/entry_form_sheet_test.dart` | Saved default kind drives new-entry sheet height and chip/category visibility; read failures fall back to Expense; edit mode ignores the preference. |
| `test/features/expense_categories/...` | Category management bloc/view/data/use-case coverage; see `docs/features/expenses.md`. |
