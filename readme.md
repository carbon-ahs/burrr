# Burrr

A personal income tracker for private-practice doctors. Burrr is intentionally **not** a billing
software. It does one thing well: let a doctor record the money received from a patient in a few
taps, then see how much came in by day, week, month, or a custom range.

> Status: project scaffold created. Application code is not implemented yet.

## How it fits the doctor's day

1. A patient is seen and pays the doctor.
2. The doctor taps the **FAB** on the dashboard.
3. A bottom sheet opens with a large amount display and a built-in numeric keypad.
   - Quick add chips (`+1000`, `+500`, `+200`, `+100`, `+50`, in BDT) add to the amount in one tap.
   - Date/time defaults to now; payment mode defaults to Cash; a note is optional.
4. The doctor taps **Save**. The entry is stored locally in SQLite.
5. The dashboard updates and shows totals, averages, a daily bar chart, and a per-day list.

## MVP scope

- **Platform:** Android. iOS is planned for later; web comes when a backend exists.
- **Storage:** local SQLite via `sqflite` is the source of truth. The app works fully offline.
- **Dashboard:** range selector (Day / Week / Month / Custom), total income, entry count,
  average per day, daily bar chart, and per-day entry list.
- **Entries:** add, edit, and delete (soft delete so future sync can carry deletions).
- **Backup:** CSV export and CSV import with versioning, validation, preview, and transactional
  commit.
- **Settings:** Light / Dark theme switch persisted in `SharedPreferences`, plus future data
  export/import entry points.
- **Out of scope for now:** accounts, billing/invoices, networking, analytics, localization.

### Decisions already made

| Topic | Decision |
| --- | --- |
| App id / package | `burrr.ahsan.dpdns.org` (display name **Burrr**) |
| Money | Whole Bangladeshi Taka stored as `int`; displayed with `৳` |
| Payment modes | Cash, Card, Mobile banking; default is Cash |
| Input | Custom in-sheet numeric keypad, not the system keyboard |
| Average per day | Total divided by **all calendar days** in the selected range |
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
      migrations.dart            # ordered version -> SQL migrations
      database_backup.dart       # backup before upgrade, restore on failure
    di/injection.dart            # get_it registrations
    error/
      failures.dart              # sealed Failure hierarchy
      exceptions.dart            # low-level exceptions mapped to failures
    repository/base_repository.dart  # shared execute() -> Either<Failure, T>
    sync/sync_outbox.dart        # outbox contract, no networking
    utils/                       # money, date ranges, formatters
  features/
    entries/                     # income entries: CRUD + entry form
    dashboard/                   # totals, chart, per-day list
    data_transfer/               # CSV export/import
    settings/                    # theme and data management UI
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

Schema version 1 uses two tables.

### `entries`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | TEXT PK | UUID v4 |
| `amount` | INTEGER | whole BDT |
| `occurred_at` | INTEGER | milliseconds since epoch |
| `note` | TEXT NULL | optional |
| `payment_mode` | TEXT | `cash`, `card`, `mobileBanking` |
| `created_at` | INTEGER | milliseconds since epoch |
| `updated_at` | INTEGER | milliseconds since epoch |
| `deleted_at` | INTEGER NULL | soft delete marker |

Index on `occurred_at`. All normal queries filter `deleted_at IS NULL`.

### `sync_outbox`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | |
| `entity_type` | TEXT | `entry` |
| `entity_id` | TEXT | entry UUID |
| `operation` | TEXT | `upsert` or `delete` |
| `created_at` | INTEGER | milliseconds since epoch |
| `attempt_count` | INTEGER | default 0 |
| `last_error` | TEXT NULL | |

Every local write appends an outbox row inside the same transaction. Nothing reads the outbox in
the MVP; it is the sync seam.

### Migrations and backups

- Schema changes are added as new entries in `migrations.dart`; never edit a shipped migration.
- Before upgrading an existing database, the database file is copied to a versioned backup
  (retain the last 3). If the upgrade throws, the backup is restored and the failure is surfaced
  instead of leaving a half-migrated database.
- Every migration gets a test using `sqflite_common_ffi`.

## CSV format (version 1)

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

- Money is an `int` number of whole Taka everywhere below the presentation layer.
- One formatter renders `৳1,000`; no ad-hoc currency formatting in widgets.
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
- [ ] Core: strings, failures, base repository, database + migrations + backups, theme, DI, router
- [ ] Entries: model, data source, repository, use cases, entry form sheet (keypad + quick chips)
- [ ] Dashboard: range selector, summaries, bar chart, per-day list
- [ ] CSV export and import
- [ ] Polish, widget tests, and Android build verification
