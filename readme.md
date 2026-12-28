# Burrr

A personal income and expense tracker for private-practice doctors. Burrr is intentionally **not** a
billing software. It does one thing well: let a doctor record money received and money spent in a
few taps, group expenses by category, then see income, expenses, and net at a glance.

> Status: core app implemented — dashboard (Income / Expenses / Net summary cards, two-line
> income/expense chart, recent entries), add/edit/delete entries with income/expense categories,
> compact one-hand entry form, category management, dark/light theme, default entry type setting,
> and the Android quick-add widget. CSV export/import and the dashboard range selector are still
> planned.

## How it fits the doctor's day

1. A patient is seen and pays the doctor, or the doctor records a practice expense.
2. The doctor taps the **FAB** on the dashboard.
3. A compact bottom sheet opens using the saved default entry type (Expense for a first-time
   user; changeable in Settings → **Entry form**), with a large amount display, an
   Income/Expense toggle, and a built-in numeric keypad.
   - Quick add chips (`+1000`, `+500`, `+200`, `+100`, `+50`, in BDT) appear only for **Income**
     and add to the amount in one tap.
   - Choosing **Expense** hides the chips and shows a category dropdown (defaults to `Others`)
     with a compact **New category** action that opens a name dialog without leaving the form.
   - When the saved default is **Income**, the sheet opens at half height; dragging it up reveals
     the keypad. An Expense-default sheet opens at its regular height.
   - Date/time defaults to now; payment mode defaults to Cash; a note is optional.
4. The doctor taps the top-right save (check) icon. The entry is stored locally in SQLite.
5. The dashboard updates the summary cards, income/expense chart, and recent entries (signed
   amounts plus category names). Tapping any entry opens the same sheet prefilled for editing or
   deletion, with update and delete icon buttons in the top-right corner.

## MVP scope

- **Platform:** Android. iOS is planned for later; web comes when a backend exists.
- **Storage:** local SQLite via `sqflite` is the source of truth. The app works fully offline.
- **Dashboard:** last 7 days Income / Expenses / Net summary cards, a two-line income/expense
  line chart, and recent entries. A Day / Week / Month / Custom range selector is planned.
- **Entries:** add, edit, and delete income or expense entries. Amounts are positive whole Taka;
  `kind` decides the sign in totals and display. Delete is a soft delete.
- **Expense categories:** manage categories from Settings; `Others` is built-in and protected;
  users can add, rename, and delete categories. A category referenced by any entry—including
  soft-deleted entries—cannot be deleted.
- **Backup (planned):** CSV export and CSV import with versioning, validation, preview, and
  transactional commit.
- **Settings:** Light / Dark theme switch and default entry type (**Expense** by default,
  selectable as Income or Expense) persisted in `SharedPreferences`, plus the Expense categories
  entry point; future data export/import entry points.
- **Out of scope for now:** accounts, billing/invoices, networking, analytics, localization.

### Decisions already made

| Topic | Decision |
| --- | --- |
| App id / package | `burrr.ahsan.dpdns.org` (display name **Burrr**) |
| Money | Whole Bangladeshi Taka stored as positive `int`; `kind` decides sign; displayed with `৳` |
| Entry kinds | Income or Expense; expenses require a category, income never has one |
| Default entry type | Expense for new entries; selectable as Income/Expense in Settings (in-app form only; home-screen quick-add widget unaffected). Income default opens the sheet at half height so dragging up reveals the keypad; quick-amount chips show only for income |
| Expense categories | `Others` is seeded at id `1`, fixed/protected; categories in use cannot be deleted (including by soft-deleted entries) |
| Payment modes | Cash, Card, Mobile banking; default is Cash |
| Edit / delete | Edit writes only when a value changed (no-op save leaves `updated_at` and outbox untouched); delete is a soft delete + outbox row in one transaction |
| Input | Custom in-sheet numeric keypad, not the system keyboard |
| Average per day | Total divided by **all calendar days** in the selected range (planned range work) |
| FAB quick chips | `+1000`, `+500`, `+200`, `+100`, `+50` (BDT) |
| Sync | Not implemented; database carries an outbox and sync columns so it can be added later |
| Dio / API layer | Deferred until sync actually exists |
| Strings | No localization framework; all UI text lives in one central strings class |
| Toolchain | FVM pinned to Flutter 3.32.4 |

## Tech stack

- **Flutter 3.32.4 / Dart 3.8.1**, managed with **FVM 4.1.0** (see `.fvmrc`).
- **State management:** `flutter_bloc` (Bloc and Cubit), `equatable`.
- **Routing:** `go_router`.
- **Functional error handling:** `dartz` (`Either<Failure, T>`).
- **Dependency injection:** `get_it`.
- **Local database:** `sqflite` + `path`.
- **Preferences:** `shared_preferences`.
- **Charts:** `syncfusion_flutter_charts`.
- **SVG rendering:** `flutter_svg` (used by the rotating loading logo).
- **Formatting:** `intl`.
- **CSV transfer:** `csv`, `file_picker`, `share_plus`, `path_provider`.
- **IDs:** `uuid`.
- **Testing:** `flutter_test`, `bloc_test`, `mocktail`, `sqflite_common_ffi`.
- **Dart 3.8:** primary constructors (Dart 3.13+) are **not** available; use classic constructors.
- **No network packages yet.** Dio, interceptors, and the generic API handler arrive with sync.

## Project structure

Feature-first clean architecture. Dependencies point inward: `presentation → domain ← data`.

```text
lib/
  main.dart                      # entry point: DI setup, runApp
  app/
    app.dart                     # MaterialApp, theme, router, app-wide ThemeCubit
    router/
      app_router.dart            # go_router routes (bottom-nav shell)
      app_routes.dart            # route path constants
    shell/app_shell_page.dart    # bottom navigation bar shell
    theme/app_theme.dart         # light and dark ThemeData
    widgets/app_logo.dart        # theme-tinted Burrr logo widget
    widgets/rotating_logo.dart   # spinning SVG logo used for loading states
  core/
    constants/app_animation.dart # shared animation durations
    constants/app_assets.dart    # bundled asset paths (PNG and SVG logo)
    constants/app_strings.dart   # every user-facing string
    database/
      app_database.dart          # open/create/close, schema version
      database_migrations.dart   # ordered version -> SQL migrations
      database_backup.dart       # backup before upgrade, restore on failure
    di/injection.dart            # get_it registrations
    error/
      failures.dart              # sealed Failure hierarchy
      exceptions.dart            # low-level exceptions mapped to failures
    repository/base_repository.dart  # shared execute() -> Either<Failure, T>
    sync/sync_outbox.dart        # outbox contract, no networking
    utils/                       # money, date ranges, formatters
    widgets/category_name_dialog.dart  # shared add/rename category dialog
  features/
    entries/                     # income/expense entries: CRUD + entry form
    expense_categories/          # category management: list, add, rename, delete
    dashboard/                   # summary cards, two-line chart, recent entries
    home_widget/                 # Android quick-add widget bridge
    data_transfer/               # CSV export/import (planned)
    settings/                    # theme and default-entry preferences, Settings UI
```

Each feature has `domain/`, `data/`, and `presentation/` folders as needed:

```text
features/<feature>/
  domain/
    entities/                    # pure Dart entities
    repositories/                # abstract repository contracts
    usecases/                    # one callable class per use case
  data/
    models/                      # database/CSV mapping models
    datasources/                 # local data sources
    repositories/                # repository implementations
  presentation/
    bloc/                        # bloc/cubit, events, states
    pages/                       # provide blocs, read navigation
    views/                       # consume blocs and render UI
    widgets/                     # reusable widgets for the feature
```

### Architecture rules

- `domain/` must not import Flutter, `sqflite`, or any other feature's data/presentation code.
- Repositories return `Either<Failure, T>`; exceptions are caught in the data layer and mapped to
  `Failure` subclasses.
- Use cases are small callable classes, one responsibility each.
- Business logic lives in blocs/cubits, never in widgets.
- Bloc/Cubit work follows the installed **bloc** skill (`.agents/skills/bloc`):
  - Page provides the bloc via `BlocProvider`; View consumes it and accepts a
    `@visibleForTesting` constructor for widget tests.
  - Events are `sealed` classes named `BlocSubject` + `Noun` + `VerbPastTense`.
  - States are `sealed` or a single class with a status enum, always `Equatable`.
  - Tests use `blocTest()` + `mocktail`; no manual stream assertions and no `mockito`.
  - No bloc-to-bloc dependencies; communicate through the UI or shared repositories.
  - `emit` only inside the event handler or cubit method that owns it.

## Database

Schema version 1 uses three tables.

### `entries`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | TEXT PK | UUID v4 |
| `amount` | INTEGER NOT NULL | positive whole BDT; kind decides sign |
| `occurred_at` | INTEGER NOT NULL | milliseconds since epoch |
| `note` | TEXT NULL | optional |
| `payment_mode` | TEXT NOT NULL DEFAULT `'cash'` | `cash`, `card`, `mobileBanking` |
| `kind` | TEXT NOT NULL DEFAULT `'income'` | `income` or `expense` (CHECK constraint) |
| `category_id` | INTEGER NULL | expense category id; NULL for income, required for expense (CHECK constraint) |
| `created_at` | INTEGER NOT NULL | milliseconds since epoch |
| `updated_at` | INTEGER NOT NULL | milliseconds since epoch |
| `deleted_at` | INTEGER NULL | soft delete marker |

Indexes: `idx_entries_occurred_at (occurred_at)` and `idx_entries_category_id (category_id)`. All
normal queries filter `deleted_at IS NULL`. List queries LEFT JOIN `expense_categories` to return
the category name without storing it on the entry.

### `expense_categories`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | `Others` is seeded with id `1`; user categories get id ≥ 2 |
| `name` | TEXT NOT NULL | trimmed; unique among active categories case-insensitively |
| `created_at` | INTEGER NOT NULL | milliseconds since epoch (seed uses `0`) |
| `updated_at` | INTEGER NOT NULL | milliseconds since epoch (seed uses `0`) |
| `deleted_at` | INTEGER NULL | soft delete marker |

- Seeded row: `(1, 'Others', 0, 0, NULL)`, with no outbox row.
- Unique partial index `idx_expense_categories_name` on `name COLLATE NOCASE WHERE deleted_at IS
  NULL`, so soft-deleted names can be reused.
- There is no `is_default` column; id `1` is the fixed `Others` category and cannot be renamed or
  deleted.
- A category cannot be deleted while any `entries` row references it—including soft-deleted rows.
  Attempting it surfaces `CategoryInUseFailure` with the reference count.

### `sync_outbox`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | |
| `entity_type` | TEXT NOT NULL | `entry` or `expense_category` |
| `entity_id` | TEXT NOT NULL | entry UUID or category id as text |
| `operation` | TEXT NOT NULL | `upsert` or `delete` |
| `created_at` | INTEGER NOT NULL | milliseconds since epoch |
| `attempt_count` | INTEGER NOT NULL DEFAULT 0 | |
| `last_error` | TEXT NULL | |

Every local write—entry create/update/delete and category add/rename/delete—appends an outbox row
inside the same transaction. Nothing reads the outbox in the MVP; it is the sync seam.

### Migrations and backups

- Schema changes are added as new entries in `DatabaseMigrations` (`database_migrations.dart`);
  never edit a shipped migration. The initial version 1 schema was edited directly before release
  to add expense tracking; existing development installs must clear their app data once.
- Before upgrading an existing database, the database file is copied to a versioned backup
  (retain the last 3). If the upgrade throws, the backup is restored and the failure is surfaced
  instead of leaving a half-migrated database.
- Every migration gets a test using `sqflite_common_ffi`.

## CSV format (version 1, planned)

> Data transfer is not implemented yet. The contract below is the original income-only version 1
> format; when CSV export/import is built it must include `kind` and category data first.

Export/import uses a header row with a schema version column:

```csv
version,id,amount,occurred_at,payment_mode,note,created_at,updated_at,deleted_at
1,0b0f...,1000,2026-12-25T09:12:00.000Z,cash,consultation,2026-12-25T09:12:00.000Z,2026-12-25T09:12:00.000Z,
```

- Importer reads **by column name**, ignoring unknown columns.
- Required: `version`, `id`, `amount`, `occurred_at`. Missing optional columns get defaults.
- Timestamps are ISO-8601 UTC; `amount` is a whole number in BDT; empty `deleted_at` means active.
- Missing `version` → rejected. Newer version than the app supports → clear "update the app"
  error. Older version → upgraded through a version chain.
- Rows are validated individually with row numbers in error messages.
- Import always shows a preview first: new, updated, unchanged, and invalid rows.
- Confirmed import commits in a single transaction (last write wins by `updated_at`) and appends
  outbox rows.
- Export excludes soft-deleted rows.

## Conventions

### Strings

No string literal may appear in a widget, screen, page, view, or bloc. Every user-facing text
lives in `AppStrings` (`lib/core/constants/app_strings.dart`) as `static const` values or
`static String` methods for parameterized messages. CSV column names are protocol constants and
stay with the CSV codec. No `flutter_localizations`, no `.arb` files.

### Money and dates

- Money is an `int` number of whole Taka everywhere below the presentation layer. Stored amounts
  stay positive; `kind` decides the sign in totals and display.
- One shared formatter renders `৳1,000`, `+৳1,000`, `-৳500`, and signed net totals; no ad-hoc
  currency formatting in widgets.
- Date ranges are calculated in one place with clear start/end boundaries:
  - Day: local midnight to next local midnight.
  - Week: Monday to next Monday (local time).
  - Month: first day of month to first day of next month.
  - Custom: user-picked inclusive dates.

### Code style

- Human-readable code; no clever shortcuts or over-abstraction.
- Keep functions small and named for what they do.
- No new dependency without asking first.
- `dev_note.md` is human-owned; agents must not edit it.

## Testing standard

A feature is not done until:

- `fvm flutter analyze` reports no issues.
- Unit tests cover use cases, repository implementations, and the CSV codec (including reordered
  columns, invalid rows, and version mismatches).
- Every public Bloc/Cubit method or event handler has a `blocTest`.
- Database migrations and backup/restore are tested.
- Page/View widget tests cover key states with mocked blocs.

## Development setup

```bash
# 1. Activate FVM (once per machine)
dart pub global activate fvm

# 2. Install and select the pinned Flutter version (once)
fvm install
fvm use

# 3. Install packages
fvm flutter pub get

# 4. Run on a connected Android device or emulator
fvm flutter run

# 5. Checks
fvm flutter analyze
fvm flutter test
```

Android SDK licenses may need accepting before a device build works:
`fvm flutter doctor --android-licenses`.

## Roadmap

- [x] Requirements and decisions documented
- [x] Flutter project scaffold
- [x] `AGENTS.md`, FVM pin, dependencies, lint rules
- [x] Core: strings, failures, base repository, database + migrations + backups, theme, DI, router
- [x] Entries: model, data source, repository, use cases, entry form sheet (keypad + quick chips),
      edit and delete, income/expense kinds
- [x] Expense categories: management screen, protected Others, add/rename/delete with in-use guard
- [x] Dashboard: summary cards, two-line income/expense chart, recent entries
- [ ] Dashboard range selector and per-day summaries
- [ ] CSV export and import (needs CSV version 1 extended for kind and categories)
- [ ] Polish, remaining widget tests, and Android build verification
