# AGENTS.md

Instructions for AI agents working on the Burrr repository. Read this before making changes.
Also read `README.md` for the product scope, schema, and CSV contract.

## Project at a glance

- **Burrr** is an offline-first personal income tracker for private-practice doctors.
- **Platform:** Android (MVP). iOS and web are future work; keep platform-specific code out of
  `domain/` and `presentation/` where possible.
- **Stack:** Flutter 3.32.4 / Dart 3.8.1 (FVM), `flutter_bloc`, `go_router`, `dartz`, `get_it`,
  `sqflite`, `shared_preferences`, `intl`, `syncfusion_flutter_charts`, `csv`, `file_picker`,
  `share_plus`, `path_provider`, `uuid`.
- **Package / app id:** `burrr.ahsan.dpdns.org`. Display name: `Burrr`.
- **No networking yet.** Dio and the API handler are deferred until sync exists. The database
  already has a `sync_outbox` table for that future work.
- `dev_note.md` is human-owned. **Never edit it.**
- `instractions.md` holds the original requirements. Treat it as reference only.

## Commands

Always use FVM (`fvm flutter`, not plain `flutter`):

```bash
fvm flutter pub get
fvm flutter analyze
fvm flutter test
fvm flutter run -d emulator-5554
fvm dart format lib test
```

If `fvm` hangs while updating the git mirror, FVM's global config may need
`fvm config --no-use-git-cache --no-update-check`. Do not change the pinned version in `.fvmrc`.

## Non-negotiable rules

1. **Follow the bloc skill** in `.agents/skills/bloc/SKILL.md` for all Bloc/Cubit work.
   - Page provides the bloc; View consumes it and has a `@visibleForTesting` constructor.
   - Events are `sealed` classes named `BlocSubject` + `Noun` + `VerbPastTense`.
   - States are `sealed` or a single class with a status enum; everything uses `Equatable`.
   - All bloc/cubit tests use `blocTest()` + `mocktail` (never manual stream assertions or
     `mockito`).
   - No bloc-to-bloc dependencies. Blocs talk through the UI or shared repositories.
   - `emit` only inside the owning event handler or cubit method.
   - Business logic lives in blocs/cubits, not widgets.
   - **Dart 3.8** means classic constructors; Dart 3.13 primary constructors are not available.
2. **No UI string literals.** No text literal may appear in widgets, screens, pages, views, or
   blocs. Every user-facing string lives in `lib/core/constants/app_strings.dart` as a
   `static const` or `static String` method. There is no localization framework.
3. **Money is whole Taka as `int`.** Store and pass whole BDT everywhere; format only at the
   presentation edge with the shared currency formatter. Never use `double` for money.
4. **Offline-first.** `sqflite` is the source of truth. Never add network calls as a requirement
   for reading or writing entries.
5. **Clean architecture boundaries.**
   - `domain/` has no Flutter, `sqflite`, or other-feature imports.
   - Repositories return `Either<Failure, T>` and extend `BaseRepository`.
   - Data sources throw `AppException` subtypes; repositories map them to `Failure`s.
   - Use cases are small callable classes with one responsibility.
6. **Human-readable code.** Prefer clear names and small functions. No clever shortcuts.
   Follow the lint rules in `analysis_options.yaml` (`prefer_single_quotes`,
   `require_trailing_commas`, `directives_ordering`, `prefer_const_constructors`, ...).
7. **No new dependencies without asking first.**
8. **Document every feature for the human owner.** After implementing or changing a feature,
   write or update a plain-language walkthrough in `docs/features/<feature>.md` (example:
   `docs/features/add-entry-flow.md`). Explain what the user sees, which files are involved, how
   data flows from the UI to the database and back, edge cases, and which tests cover it. If the
   design changes, also update `docs/architecture.md`.

## Architecture layout

```text
lib/
  main.dart
  app/
    app.dart
    router/app_router.dart
    theme/app_theme.dart
  core/
    constants/app_strings.dart
    database/
      app_database.dart
      database_migrations.dart
      database_backup.dart
    di/injection.dart
    error/
      failures.dart
      exceptions.dart
    repository/base_repository.dart
    sync/
    utils/
    widgets/ (shared category name dialog)
  features/
    entries/
      domain/ (entities, repositories, usecases)
      data/ (models, datasources, repositories)
      presentation/ (bloc, pages, views, widgets)
    expense_categories/
      domain/ (entities, repositories, usecases)
      data/ (models, datasources, repositories)
      presentation/ (bloc, pages, views, widgets)
    dashboard/
    home_widget/
    data_transfer/
    settings/
```

Dependency direction: `presentation -> domain <- data`. Register dependencies in
`lib/core/di/injection.dart` using `get_it`.

## Database rules

- Schema version lives in `DatabaseMigrations` (`lib/core/database/database_migrations.dart`).
  Add a new `Migration` entry with the next version; **never edit a shipped migration**.
- Every schema change must update the tests in `test/core/database/` and the docs in
  `README.md`.
- `AppDatabase` backs up the database file before a version upgrade and restores it if the
  upgrade throws. Keep this behavior intact.
- Every table write that changes user data also appends a `sync_outbox` row in the same
  transaction.
- Deletes are soft deletes (`deleted_at`), and normal queries filter `deleted_at IS NULL`.

### Current schema (version 1)

- `entries`: `id` (UUID text PK), `amount` (int, positive whole BDT; `kind` decides sign),
  `occurred_at` (ms epoch), `note` (nullable), `payment_mode` (`cash` / `card` / `mobileBanking`),
  `kind` (`income` / `expense`; defaults to `income`), `category_id` (nullable int; NULL for
  income, required for expense—enforced by CHECK), `created_at`, `updated_at`, `deleted_at`.
  Indexes on `occurred_at` and `category_id`.
- `expense_categories`: `id` (int PK AUTOINCREMENT; seeded `Others` at id `1`, timestamps `0`),
  `name` (trimmed; case-insensitive unique among active rows via partial index),
  `created_at`, `updated_at`, `deleted_at`. No `is_default` column. `Others` cannot be renamed or
  deleted. Deleting a category is blocked while ANY `entries` row references it (including
  soft-deleted entries) → `CategoryInUseException(entryCount)` → `CategoryInUseFailure(entryCount)`.
- `sync_outbox`: `id`, `entity_type` (`entry` / `expense_category`), `entity_id` (UUID or category
  id as text), `operation` (`upsert` / `delete`), `created_at`, `attempt_count`, `last_error`.
- Every entry or category write appends its outbox row in the same transaction. Deleting an entry
  is a soft delete; editing an entry with no changed field values is a no-op (no write, no outbox
  row, `updated_at` unchanged).

## CSV rules

- Current CSV version is 1. Header columns:
  `version,id,amount,occurred_at,payment_mode,note,created_at,updated_at,deleted_at`.
- CSV data transfer is not implemented yet; when it is built, extend version 1 to carry `kind` and
  category data before shipping.
- Parse by column name; ignore unknown columns; do not rely on column order.
- Missing `version` is rejected. A newer version shows an "update the app" error. Older
  versions go through an upgrade chain.
- Validate rows individually with row numbers; show a preview before committing.
- Commit an import in one transaction with last-write-wins by `updated_at`.
- Never export soft-deleted rows.

## Testing standard

A change is not done until `fvm flutter analyze` is clean and `fvm flutter test` passes.

- Unit-test use cases, repository implementations, and CSV codec edge cases.
- Every bloc/cubit event handler or method needs a `blocTest`.
- Database migration, backup, and restore behavior is tested with `sqflite_common_ffi`.
- Page/View tests mock the bloc with `MockBloc`/`MockCubit` and use the `@visibleForTesting`
  View constructor.

## Feature checklist

When adding a feature:

1. Create the folder layout (`domain/`, `data/`, `presentation/`) under `lib/features/<feature>`.
2. Mirror tests under `test/features/<feature>/`.
3. Add strings to `AppStrings` first; never hardcode text in UI or blocs.
4. Add DI registrations in `injection.dart`.
5. For database changes: new migration + tests + README update.
6. For state: sealed events/states with Equatable, Page/View split, `blocTest` coverage.
7. Run `fvm dart format lib test`, `fvm flutter analyze`, and `fvm flutter test`.
8. Write or update the feature walkthrough in `docs/features/<feature>.md` so the human owner can
   understand what was built and why.

## Known environment notes

- `syncfusion_flutter_charts` resolves to `31.1.19` under Flutter 3.32.4 / Dart 3.8.1; the
  requested 36.x needs a newer SDK. Revisit if the Flutter pin is raised.
- Android SDK licenses may need accepting before a device build:
  `fvm flutter doctor --android-licenses`.
