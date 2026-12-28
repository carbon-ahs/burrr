# Burrr — Architecture

This document describes how Burrr is structured, why it is structured that way, and the rules
that keep it maintainable as features are added. It is a design reference for developers and
AI agents. For setup commands and contributor rules see `AGENTS.md`; for the product summary
and contracts see `README.md`.

> Status: core foundation, entry creation/editing/deletion (income and expenses), expense category
> management, the dashboard (Income / Expenses / Net summary cards, last-seven-days two-line
> chart, recent entries), All entries with amount search, kind/date-range filters, and date sorting, bottom navigation, the
> Settings dark/light theme switch and default entry type preference, and the Android quick-add
> home screen widget are implemented. Data transfer and the dashboard range selector are planned;
> this document describes the target architecture they must follow.

---

## 1. Goals and constraints

| Goal | Architectural consequence |
| --- | --- |
| Works fully offline | SQLite is the source of truth; no feature needs the network to read or write entries. |
| Fast, low-friction entry | One bottom sheet with a custom keypad and quick-add chips; form logic lives in a dedicated Bloc. |
| User data survives updates | Versioned migrations, automatic file backup before upgrade, restore on failure, plus CSV export/import. |
| Sync can be added later without a rewrite | Outbox table, soft deletes, UUID primary keys, and timestamps from day one. |
| Human-readable code | Feature-first layout, small classes, explicit boundaries, no clever abstractions. |
| Testable | Business logic sits in domain and blocs; data sources and blocs are tested with fakes/mocks. |
| Android-first, cross-platform later | Domain and presentation contain no platform-specific code; storage is behind repository interfaces. |

Out of scope for the MVP: billing/invoicing, patient records, accounts, networking, analytics,
localization.

---

## 2. System overview

Burrr is a single Flutter application organized by feature. Each feature is split into three
layers with a strict dependency rule:

```text
                 ┌──────────────────────────────────────────────┐
                 │              Presentation                  │
                 │  Pages, Views, Widgets, Blocs/Cubits        │
                 │  - renders state, sends events                │
                 │  - business logic only in blocs/cubits        │
                 └───────────────────┬──────────────────────────┘
                                     │ depends on
                                     ▼
                 ┌──────────────────────────────────────────────┐
                 │                 Domain                       │
                 │  Entities, Repository contracts, Use cases   │
                 │  - pure Dart, no Flutter/sqflite imports      │
                 │  - one use case = one callable class          │
                 └───────────────────▲──────────────────────────┘
                                     │ implements contracts
                 ┌───────────────────┴──────────────────────────┐
                 │                  Data                        │
                 │  Models, Local data sources, Repositories    │
                 │  - SQLite via sqflite, files via dart:io      │
                 │  - exceptions mapped to Failure via base repo │
                 └──────────────────────────────────────────────┘

  Cross-cutting core: error types, base repository, database, DI, strings, utils, sync seam
```

Unidirectional data flow for a user action:

1. A widget calls a Bloc/Cubit method or adds an event.
2. The Bloc/Cubit calls a use case.
3. The use case calls a repository contract.
4. The repository implementation asks a data source to read/write SQLite (or a file).
5. The data source throws an exception on failure; the repository converts it to
   `Left(Failure)` and success to `Right(value)`.
6. The Bloc/Cubit maps the result into a new state; the View rebuilds.

---

## 3. Directory structure

```text
lib/
  main.dart                         # bootstrap: bindings, DI, runApp
  app/
    app.dart                        # MaterialApp, theme, router, app-wide ThemeCubit
    router/app_router.dart          # go_router route table (StatefulShellRoute)
    router/app_routes.dart          # route path constants
    shell/app_shell_page.dart       # bottom navigation bar shell
    theme/app_theme.dart            # light/dark ThemeData built from one seed
    widgets/app_logo.dart           # Burrr logo widget used in app bars
  core/
    constants/app_assets.dart       # bundled asset paths (logo)
    constants/app_strings.dart      # every user-facing string
    database/
      app_database.dart             # connection owner, version check, backup/restore
      database_migrations.dart      # ordered Migration list, runner
      database_backup.dart          # file copy, retention, restore
    di/injection.dart               # get_it registrations
    error/
      failures.dart                 # sealed Failure hierarchy
      exceptions.dart               # sealed AppException hierarchy
    repository/base_repository.dart # execute() -> Either<Failure, T>
    sync/                           # outbox constants/contracts (future sync)
    utils/                          # money formatter, date range helpers
    widgets/                        # shared widgets (category name dialog)
  features/
    entries/
      domain/
        entities/                   # MoneyEntry, EntryKind, PaymentMode
        repositories/               # EntryRepository contract
        usecases/                   # AddEntry, UpdateEntry, DeleteEntry, GetRecentEntries, GetAllEntries
      data/
        models/                     # EntryModel (row <-> entity mapping)
        datasources/                # EntryLocalDataSource (sqflite queries, joins, transactions)
        repositories/               # EntryRepositoryImpl
      presentation/
        bloc/                       # EntryFormBloc, AllEntriesBloc and friends
        pages/                      # provides blocs, opens the entry sheet
        views/                      # consumes blocs and renders UI
        widgets/                    # keypad, quick amount chips, entry rows
    expense_categories/
      domain/
        entities/                   # ExpenseCategory (Others id = 1)
        repositories/               # ExpenseCategoryRepository contract
        usecases/                   # Get/Add/Rename/DeleteExpenseCategory
      data/
        models/                     # ExpenseCategoryModel
        datasources/                # ExpenseCategoryLocalDataSource
        repositories/               # ExpenseCategoryRepositoryImpl
      presentation/
        bloc/                       # ExpenseCategoriesBloc
        pages/                      # ExpenseCategoriesPage
        views/                      # ExpenseCategoriesView
        widgets/                    # ExpenseCategoryTile
    dashboard/
      domain/                       # DailySummary, WeeklySummary, GetLastSevenDaysSummary
      presentation/                 # DashboardBloc, DashboardPage/View, two-line chart, recent rows
    home_widget/
      domain/                       # QuickAddRequest, QuickAddWidgetRepository, AddQuickEntry
      data/                         # QuickAddWidgetPlatformDataSource, QuickAddWidgetRepositoryImpl
      presentation/                 # QuickAddWidgetBackgroundHandler (no Flutter UI)
      quick_add_widget_entrypoint.dart # headless Dart bootstrap for the Android widget
    data_transfer/                  # planned (no code yet)
      domain/                       # CSV codec contract, ImportPreview
      data/                         # CsvEntryCodec, file picker/share wrappers
      presentation/                 # export/import blocs, preview page
    settings/
      domain/                       # AppThemePreference, DefaultEntryKind, repositories, get/set use cases
      data/                         # SharedPreferences data sources, repository implementations
      presentation/                 # ThemeCubit, DefaultEntryKindCubit, SettingsPage/View
test/
  core/                             # mirrors lib/core structure
  features/                         # mirrors lib/features structure
  helpers/                          # shared test helpers (pumpApp, fakes, fixtures)
docs/
  architecture.md                   # this document
  initial-instractions.md           # original requirements (reference)
  features/                         # plain-language feature walkthroughs
  plans/                            # implementation plans
```

Rules:

- Feature folders are created only when the feature is implemented.
- Tests mirror the `lib/` path one-to-one (`lib/features/entries/domain/usecases/add_entry.dart`
  ↔ `test/features/entries/domain/usecases/add_entry_test.dart`).
- Shared code goes in `core/` only when at least two features need it; feature-specific code
  stays inside the feature.

---

## 4. Layer responsibilities and dependency rules

### Dependency direction

`presentation → domain ← data`. Also allowed: any layer → `core`; feature → another feature's
`domain` only (never its `data` or `presentation`).

Forbidden:

- `domain` importing Flutter, `sqflite`, `dart:io`, or data/presentation code.
- `presentation` importing data sources, `sqflite`, or models directly.
- One feature's `presentation` importing another feature's `presentation` (navigation happens
  through `go_router`, shared state through repositories).
- Bloc-to-bloc dependencies.

### Domain layer

- **Entities:** immutable value objects built with `Equatable`; pure Dart. Examples:
  - `MoneyEntry`: id, amount (positive whole BDT), kind (`income` / `expense`), categoryId
    (nullable; required for expense, null for income), categoryName (populated by list joins,
    not stored on the row), occurredAt, note, paymentMode, createdAt, updatedAt, deletedAt.
  - `ExpenseCategory`: id, name, createdAt, updatedAt, deletedAt; `othersId = 1` and `isOthers`.
  - `AppThemePreference` (`light` / `dark`) and `DefaultEntryKind` (`income` / `expense`):
    settings-only enums kept separate from entries `EntryKind` so feature domains do not depend
    on each other; presentation maps `DefaultEntryKind` to `EntryKind` when opening the form.
- **Repository contracts:** abstract classes returning `Future<Either<Failure, T>>` (or
  `Stream` where needed). Named from the consumer's perspective (`EntryRepository`,
  `ExpenseCategoryRepository`).
- **Use cases:** one class, one public `call` method, one responsibility. They receive the
  repository through the constructor. Examples:
  - `AddEntry` — validates the entry (including kind/category rules), calls `EntryRepository.add`.
  - `UpdateEntry` — validates, treats an unchanged save as a no-op (returns original without
    calling the repository), otherwise refreshes `updatedAt` from the injected clock and updates.
  - `DeleteEntry` — soft-deletes an entry using the injected clock.
  - `GetRecentEntries` / `GetAllEntries` — latest `limit` active entries / every active entry.
  - `WatchEntryChanges` — exposes the `EntryRepository.watchChanges()` invalidation stream so
    page blocs can reload after entry writes without depending on each other.
  - `GetExpenseCategories` / `AddExpenseCategory` / `RenameExpenseCategory` /
    `DeleteExpenseCategory` — category list/add/rename/delete; add and rename trim and validate
    names (non-empty, max 40), then pass the injected clock.
  - `GetThemePreference` / `SetThemePreference` and `GetDefaultEntryKind` /
    `SetDefaultEntryKind` — read and persist the settings preferences.
  - Dashboard calculations (`GetLastSevenDaysSummary`) live in a domain use case so they are
    testable without UI.

### Data layer

- **Models** hold mapping to and from SQLite rows and CSV rows. Keeping mapping out of entities
  prevents storage details from leaking into the domain.
- **Local data sources** own SQL. Example: `EntryLocalDataSource` takes the `AppDatabase`,
  performs queries, and throws `DatabaseException`/`ValidationException` on failures. It joins
  `expense_categories` for list reads, verifies an active category when writing expenses, and
  performs entry + outbox writes in one transaction. `ExpenseCategoryLocalDataSource` enforces
  protected `Others`, active-name uniqueness (case-insensitive), and in-use delete blocking
  inside the delete transaction.
- **Repository implementations** extend `BaseRepository`, accept data sources, call
  `execute(...)`, validate input where appropriate, and translate exceptions (including
  `CategoryInUseException` and `EntryNotFoundException`) into domain failures/results.
  `EntryRepositoryImpl` also owns a broadcast `StreamController<void>` and emits one change
  notification after each successful `add`, `update`, or `delete`; nothing is emitted when a
  write fails, and the notification is never moved before the awaited write. The stream carries
  no payload — it is an invalidation signal for the page blocs, which then reload through their
  existing read use cases. Because the repository is a lazy singleton, every in-process use case
  shares the same controller. Writes from a separate isolate (for example the quick-add home
  screen widget) use their own repository instance and therefore do not publish to this stream.
- File-based features (CSV import/export) wrap `dart:io`/plugin calls in dedicated services
  that can be faked in tests.

### Presentation layer

- **Pages** are thin: create/provide the Bloc (with dependencies from `get_it`), dispatch the
  initial event, and host the View.
- **Views** are widgets with a `@visibleForTesting` constructor that accepts an already
  constructed Bloc, consume state via `BlocBuilder`/`BlocSelector`/`BlocListener`, and never
  contain business logic or string literals.
- **Widgets** are reusable presentation pieces scoped to the feature.
- Business rules (validation, calculation, formatting decisions) only live in blocs/cubits or
  domain; views only format with shared formatters and render.

---

## 5. Cross-cutting core

### Error handling

Two parallel sealed hierarchies:

- `AppException` (data layer): `DatabaseException`, `ValidationException`, `CsvException`,
  `CategoryInUseException(entryCount)`, `EntryNotFoundException`, `WidgetBridgeException`
  (quick-add widget channel).
- `Failure` (domain boundary): `DatabaseFailure`, `ValidationFailure`, `CsvFailure`,
  `CategoryInUseFailure(entryCount)`, `EntryNotFoundFailure`, `UnexpectedFailure`. All extend
  `Equatable`. `CategoryInUseException` and `EntryNotFoundException` map to their matching
  failures; `WidgetBridgeException` maps to `UnexpectedFailure`.

`BaseRepository.execute(action)` catches `AppException` and maps it to the matching `Failure`;
any other error becomes `UnexpectedFailure`. Repositories return `Either<Failure, T>` from
`dartz`. UI maps the failure **type** to a message from `AppStrings`, never showing
developer-facing exception text directly.

### Dependency injection

`get_it` is configured once in `lib/core/di/injection.dart`, called from `main`.

- `AppDatabase` = lazy singleton (connection opened on first access).
- Data sources, repositories, and use cases = lazy singletons.
- Blocs/Cubits are created per screen by `BlocProvider` (not global singletons), so their
  lifecycle matches the page; app-wide cubits such as the theme cubit are provided above the
  router.

### Routing

`go_router` owns navigation. The app uses a `StatefulShellRoute.indexedStack` with a bottom
navigation bar (`AppShellPage`) and three branches:

| Route | Purpose |
| --- | --- |
| `/` | Dashboard (tab 0) |
| `/entries` | All payments / entries list (tab 1); also reached from **See all** |
| `/settings` | Settings: dark/light mode switch, default entry type, and Expense categories entry (tab 2) |
| `/settings/expense-categories` | Expense categories management (list/add/rename/delete), nested under the Settings branch |
| `/entries/new` (planned route; currently a bottom sheet from the dashboard FAB) | New entry form |
| `/entries/:id/edit` (planned route; currently the same sheet opened from a row) | Edit/delete existing entry |
| `/settings/import` (planned) | CSV import preview and confirmation |

Entry create/edit uses a draggable bottom sheet opened from the dashboard FAB or by tapping an
entry row. The sheet pops with `EntryFormResult?` (`saved`, `updated`, `deleted`, or `null` when
dismissed) so the calling view can show the confirmation snackbar. Refreshing data is decoupled
from navigation: the singleton `EntryRepository` publishes a change notification on its
broadcast stream after each successful
write, and both `DashboardBloc` and `AllEntriesBloc` subscribe through `WatchEntryChanges` and
dispatch their own data-request event. This matters with `StatefulShellRoute.indexedStack`,
because retained branches (and their blocs) stay alive while another tab is visible; the shared
stream updates both branches without creating a bloc-to-bloc dependency. Each bloc cancels only
its own subscription in `close()`. The stream is in-process and non-replaying, so pages still
dispatch their initial load event. The bottom navigation shell and Settings screen are described
in `docs/features/bottom-navigation.md` and `docs/features/settings.md`.

### Strings

No localization framework. Every user-facing string lives in
`lib/core/constants/app_strings.dart` as a `static const` or `static String` method for
parameterized messages. Widgets, pages, views, and blocs contain no text literals. CSV
column names and database constants are protocol/storage identifiers, not UI strings, and live
with their codecs.

### Money, dates, and identifiers

- Money: positive whole Bangladeshi Taka stored and passed as `int`; `kind` decides the sign in
  totals and display. One shared formatter renders plain (`৳1,000`), income (`+৳1,000`), expense
  (`-৳500`), signed net (or `৳0`), and compact chart-axis labels (`৳1K`).
- Timestamps: stored as integer milliseconds since epoch (UTC). Local-day grouping and range
  boundaries are computed in one place (utils/domain helper), never ad hoc in widgets.
- Ranges: Day = local midnight to next local midnight; Week = Monday to next Monday; Month =
  first day to first day of next month; Custom = inclusive start/end dates converted to
  boundaries in local time.
- Identifiers: entry ids are UUID v4 strings generated at creation time; expense category ids
  are autoincrement integers with `Others` fixed at `1`. IDs are never reused.

---

## 6. Database architecture

### Schema version 1

**`entries`**

| Column | Type | Notes |
| --- | --- | --- |
| `id` | TEXT PK | UUID v4 |
| `amount` | INTEGER NOT NULL | positive whole BDT; `kind` decides sign |
| `occurred_at` | INTEGER NOT NULL | ms since epoch; the time of payment |
| `note` | TEXT NULL | optional |
| `payment_mode` | TEXT NOT NULL DEFAULT 'cash' | `cash`, `card`, `mobileBanking` |
| `kind` | TEXT NOT NULL DEFAULT 'income' | `income` or `expense` (CHECK) |
| `category_id` | INTEGER NULL | expense category id; CHECK: NULL for income, required for expense |
| `created_at` | INTEGER NOT NULL | ms since epoch |
| `updated_at` | INTEGER NOT NULL | ms since epoch |
| `deleted_at` | INTEGER NULL | soft delete marker |

Indexes: `idx_entries_occurred_at (occurred_at)` and `idx_entries_category_id (category_id)`.

**`expense_categories`**

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | `Others` seeded at id `1`; user categories get id >= 2 |
| `name` | TEXT NOT NULL | trimmed; unique among active rows case-insensitively |
| `created_at` | INTEGER NOT NULL | ms since epoch (seed uses `0`) |
| `updated_at` | INTEGER NOT NULL | ms since epoch (seed uses `0`) |
| `deleted_at` | INTEGER NULL | soft delete marker |

- Seed row: `(1, 'Others', 0, 0, NULL)` with no outbox row.
- Partial unique index `idx_expense_categories_name` on `name COLLATE NOCASE WHERE deleted_at IS
  NULL`; names of soft-deleted categories can be reused.
- No `is_default` column. `Others` is protected and cannot be renamed or deleted.

**`sync_outbox`**

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER PK AUTOINCREMENT | |
| `entity_type` | TEXT NOT NULL | `entry` or `expense_category` |
| `entity_id` | TEXT NOT NULL | entry UUID or category id as text |
| `operation` | TEXT NOT NULL | `upsert` or `delete` |
| `created_at` | INTEGER NOT NULL | ms since epoch |
| `attempt_count` | INTEGER NOT NULL DEFAULT 0 | |
| `last_error` | TEXT NULL | |

Index: `idx_sync_outbox_entity (entity_type, entity_id)`.

### Write rules

- Every entry create/update appends an outbox row (`entity_type = entry`, `operation = upsert`)
  in the same SQLite transaction as the entry change. Deleting an entry writes a soft delete
  (`deleted_at`, `updated_at`) and appends an outbox `delete` row in the same transaction.
- Updating or deleting an entry that is missing or already soft-deleted fails with
  `EntryNotFoundException` -> `EntryNotFoundFailure`.
- Updating an entry with unchanged normalized field values is a no-op handled in `UpdateEntry`:
  no repository call, no database write, no outbox row, and `updated_at` stays unchanged.
- Category add/rename writes the row and appends an outbox `upsert` (`entity_type =
  expense_category`, `entity_id` = category id as text) in one transaction; delete soft-deletes
  the category and appends an outbox `delete` row in the same transaction.
- Category writes enforce trimmed non-empty names of at most 40 characters, case-insensitive
  uniqueness among active categories, active-row existence, and protection of `Others`.
- Deleting a category is blocked while any `entries` row references it—including soft-deleted
  rows—with `CategoryInUseException(entryCount)` -> `CategoryInUseFailure(entryCount)`.
- Saving an expense verifies that its category exists and is active inside the entry write
  transaction.
- All normal reads filter `deleted_at IS NULL`; list queries LEFT JOIN `expense_categories` to
  expose the category name without storing it on the entry row.
- Sorting is by `occurred_at` (with `created_at` as a stable tiebreaker): newest first for
  recent/all lists, oldest first for range queries.

### Migrations

- Migrations are an ordered immutable list of `(version, statements)`.
- New schema changes append a new version. Existing shipped migrations are never edited or
  reordered.
- Expense tracking was added by editing version 1 directly before release (no users yet), so
  schema version remains `1`. Development devices that already created the older version 1
  database must clear app data once; any future schema change adds version `2` and later.
- `DatabaseMigrations` runs only versions greater than the current `user_version`.

### Data safety on upgrade

`AppDatabase` opens the database through this sequence:

1. Resolve the database path and read `PRAGMA user_version` (if the file exists).
2. If the current version is lower than the app's latest version, copy the database file to
   the backups directory with a name containing the old version and a sortable timestamp.
3. Open the database with `onCreate`/`onUpgrade` running the required migrations.
4. If opening or migrating throws, restore the backup over the database file (removing SQLite
   sidecar files `-wal`, `-shm`, `-journal`) and rethrow so the UI can report a failure.

Backups are kept in a `backups/` directory next to the database; the newest three are
retained. Restoring happens only when a backup was taken during the current open attempt.

---

## 7. Sync readiness (future)

The MVP has no networking. The design leaves a clean seam:

- Server-assignable identity: UUID primary keys.
- Deletion propagation: soft deletes with timestamps.
- Change tracking: `sync_outbox` rows written transactionally on every local mutation of user
  data (entry and `expense_category` create/update/delete). The in-process
  `EntryRepository.watchChanges()` stream is separate and only notifies same-isolate page blocs;
  a future background sync pull must publish an equivalent notification (or go through the
  repository) if open screens should refresh.
- Conflict resolution later based on `updated_at` (last write wins) with server-side rules.
- Data access already goes through repository contracts, so a remote data source can be added
  without touching domain or presentation.

When sync is introduced: add a `sync/` feature with an outbox processor, a Dio-based remote
data source with interceptors (auth, retry/backoff, logging), a generic API handler mapping
HTTP responses/errors to `Either`, and a sync-status indicator. No Dio code exists today.

---

## 8. State management

Every Bloc/Cubit follows the installed bloc skill in `.agents/skills/bloc`.

### Rules

- Sealed events named `BlocSubject` + `Noun` + `VerbPastTense` (for example
  `EntryFormSubmitted`, `EntryFormQuickAmountTapped`).
- States are sealed classes when every state is distinct, or a single class with a status
  enum plus `copyWith` when previous data persists during loading/submission. All states and
  events extend `Equatable`.
- `emit` only inside the handler or cubit method that owns the operation.
- No bloc-to-bloc dependencies. Screens communicate via returned navigation results, shared
  repositories, or repository-level change streams observed independently by each bloc.
- Use `blocTest()` from `bloc_test` with `mocktail` for all bloc/cubit tests.
- Catch failures from use cases inside the bloc, report them with `addError` when useful, and
  emit a failure state carrying a `Failure` (or an error kind) that the View maps to strings.

### Units

| Unit | Type | Responsibility |
| --- | --- | --- |
| `EntryFormBloc` | Bloc | Implemented. Loads expense categories; handles amount entry via keypad/chips, Income/Expense kind, category selection, inline category creation, date-time, payment mode, note, validation, and add/update/delete submission. Emits `EntryFormResult` so the sheet closes with `saved`, `updated`, or `deleted`. |
| `DashboardBloc` | Bloc | Implemented. Loads the last-7-days `WeeklySummary` (summary cards + daily series) and the 3 most recent entries; subscribes to `WatchEntryChanges` and reloads on repository changes. Range selector is planned. |
| `AllEntriesBloc` | Bloc | Implemented. Loads every active entry for `/entries`, keeps the rows in memory, filters them through `FilterEntries` by amount search, kind, and inclusive local date range, sorts them through `SortEntries` by date order, and reloads (keeping the active filter and sort order) when `WatchEntryChanges` reports a change. |
| `ExpenseCategoriesBloc` | Bloc | Implemented. Loads categories and handles add/rename/delete with per-dialog action status/failure; updates the list after successful repository writes and clears action results when dialogs open or close. |
| `ImportExportBloc` (or `BackupBloc`) | Bloc | Planned. Export creation/sharing and CSV import file selection → preview → commit flow. |
| `ThemeCubit` | Cubit | Implemented. Current `ThemeState`; loads from and persists to `SharedPreferences` through `ThemeRepository` and use cases. Provided above `MaterialApp.router`. |
| `DefaultEntryKindCubit` | Cubit | Implemented. Current `DefaultEntryKindState` (default Expense); loads from and persists to `SharedPreferences` through `EntryDefaultsRepository` and use cases. Created per Settings screen from a `get_it` factory. |

Dashboard calculations are performed by domain code called from the bloc, so they can be
unit-tested without widgets.

---

## 9. Presentation design

### Entry form bottom sheet

- Opened from the dashboard FAB as a draggable modal sheet; new entries use the saved default
  entry type (Expense for a first-time user, changeable in Settings → **Entry form**). The
  preference is read only for new entries; edit sheets ignore it. See
  `docs/features/add-entry-flow.md`.
- **Expense default:** opens at the sheet's regular height with **Expense** selected, **Others**
  preselected, and no quick-amount chips.
- **Income default:** opens at half height inside a `DraggableScrollableSheet` (`expand: false`,
  initial/min 0.5, snap to `[0.5, 1.0]`); dragging the sheet up reveals the custom keypad.
- Compact layout: an Income/Expense segmented button, a large amount readout formatted with the
  shared currency formatter, and a dense note field.
- Quick-add chip row (`+1000`, `+500`, `+200`, `+100`, `+50` BDT) appears only while **Income**
  is selected; selecting **Expense** hides it and shows the category row (dropdown + compact
  **New category** action) instead.
- Expense category row: a **Category** dropdown listing `Others` plus active categories and a
  compact **New category** action that opens the shared `CategoryNameDialog`. A successful
  inline add selects the new category; loading failures show an inline retry.
- Date/time picker chip (defaults to now), payment mode dropdown (defaults to Cash), optional
  note.
- Title row has top-right icon actions: a filled check `IconButton` (tooltip "Save entry" or
  "Update entry", spinner while saving) and, in edit mode, a trash `IconButton` (tooltip "Delete
  entry") beside it. There are no bottom Save/Delete text buttons. Delete opens a confirmation
  dialog and soft-deletes on confirm.
- Custom in-sheet numeric keypad (digits, `00`, backspace, clear) with compact 48 px button
  height so the system keyboard does not cover the layout.
- Save action dispatches `EntryFormSubmitted`; validation errors come from state. Saving an edit
  with unchanged field values is a no-op write that still closes the sheet as updated.
- The sheet returns `EntryFormResult` (`saved`, `updated`, `deleted`) or `null` when dismissed.
- Editing reuses the same compact form pre-filled from an entry at regular height.

### Dashboard

- App bar with the Burrr logo, titled "Dashboard", and the add-entry FAB.
- Three last-7-days summary cards: **Income** (`৳x`), **Expenses** (`৳x`), and **Net** (signed
  total, `৳0` when balanced), computed by `GetLastSevenDaysSummary`.
- **Last 7 days** card with a Syncfusion two-line chart of income and expense totals per local
  calendar day ending today; empty days are zero, the axis shows weekday names and compact Taka
  labels, and tapping a point shows a tooltip.
- **Recent entries** list of the 3 newest active entries with signed amount, category (for
  expenses), note, payment mode, and time, plus a **See all** button that navigates to
  `/entries`. Tapping a row opens the edit/delete sheet prefilled with that entry.
- Loading/error states with retry; after a successful add/update/delete the repository change
  stream reloads the dashboard automatically (keeping existing data visible during silent
  refreshes) and the sheet result shows the saved/updated/deleted snackbar.
- Planned extensions: range selector with previous/next navigation and custom range, per-day
  average, and per-day grouped list. The repository already exposes `getInRange`, `getRecent`,
  and `getAll` through use cases.

### All entries

- Implemented at `/entries` (also reached from **See all**). Shows every active entry, newest
  first by default, using the shared `EntryPaymentTile` (signed amount and date/time, plus
  entry-type icon).
- Top bar: an amount search field (placeholder **Search amount**, digits only) that searches
  immediately on every keystroke, a magnifying-glass search icon button, a filter icon button
  that toggles a collapsible chip panel, and a sort icon button that toggles newest-first /
  oldest-first date order. Every filter-icon tap resets kind and date range to defaults while
  preserving the amount search; there is no separate clear-filters button. The panel contains
  kind chips **All / Income / Expense** (All selected by default) and a **Date range** chip that
  opens the Material date range picker. Search and chip filters combine in memory through
  `FilterEntries`, then `SortEntries` orders the visible rows; empty states distinguish "no
  entries yet" from "no matching entries".
- Tapping a row opens the same edit/delete sheet; the bloc reloads on repository changes from
  either tab while keeping the active filter. See `docs/features/all-entries.md`.

### Expense categories

- Implemented at `/settings/expense-categories`. Lists active categories ordered by id, with
  **Others** locked and non-Others rows offering rename/delete actions.
- Add (FAB) and rename use the shared `CategoryNameDialog`; delete shows a confirmation dialog.
  In-use deletions keep the dialog open and show the count-aware message. Inline feedback covers
  validation errors, duplicate names, and loading/retry. See `docs/features/expenses.md`.

### Theme

- Light and dark `ThemeData` generated from a single seed color; Material 3.
- The Settings tab has a one-switch dark/light mode toggle (`Dark mode`). It is persisted in
  `SharedPreferences` by `ThemeCubit` (registered through `ThemeRepository` and use cases) and
  used above the router in `MaterialApp.router`. See `docs/features/settings.md`.

### Branding

- The dental mirror and probe mark in `assets/images/svgs/dental-bur.svg` is the app logo.
- Android launcher icons are generated from it as legacy mipmaps plus adaptive (v26) and
  monochrome (v33) icon layers.
- In-app, `AppLogo` renders the bundled PNG tinted to `ColorScheme.onSurface`; the dashboard
  app bar uses it. See `docs/features/app-branding.md`.

### Settings

- Implemented: one dark/light mode switch and a default entry type (**Income** / **Expense**,
  default Expense) segmented control, both persisted in `SharedPreferences`
  (`settings.dark_mode`, `settings.default_entry_kind`). **Expense categories** navigates to the
  category management screen. See `docs/features/settings.md`.
- Planned: CSV export and import entry points (leading to the data transfer flow), with
  plain-language descriptions.

---

## 10. CSV data transfer architecture (planned)

> Status: not implemented. No `data_transfer` code exists yet. The version 1 header below is the
> original income-only contract from `AGENTS.md`; before shipping, version 1 must be extended to
> carry each entry's `kind` and expense category data (and the expense categories themselves) so
> a backup restores the full schema. Parsing, validation, preview, and import must likewise
> understand `kind` and the income/expense category rules (expenses require a category, income
> never has one).

### Format (version 1 — baseline to extend)

Header columns:
`version,id,amount,occurred_at,payment_mode,note,created_at,updated_at,deleted_at`.

- `amount` is a whole BDT integer; timestamps are ISO-8601 UTC; empty `deleted_at` for active
  rows. Export excludes soft-deleted rows (entries and the extension for categories).
- Header row is mandatory. Parsing is by column name, ignoring unknown columns and tolerating
  any column order.
- Required columns: `version`, `id`, `amount`, `occurred_at`. Optional missing columns get
  defaults (`payment_mode = cash`, `note = null`, timestamps derived from `occurred_at`).

### Versioning policy

- Missing or unreadable `version` → the file is rejected.
- Version newer than the app supports → rejected with a message telling the user to update
  the app.
- Older version → each older version has an upgrade step to the next version before normal
  parsing; steps are registered in order and never removed until the version is unsupported.
- Version 1 is the current format; before shipping, extend version 1 with the required `kind`
  and category data, then treat it as frozen. Any later format change adds a new version with
  an upgrade step.

### Import pipeline

1. **Pick file:** user selects a CSV file.
2. **Read and parse:** decode rows, check header/version, parse each row independently.
3. **Validate:** required fields, integer amount, valid timestamps, known payment mode, kind and
   category validity (after the extension), duplicate IDs inside the file. Errors are collected
   with row numbers rather than aborting on the first bad row.
4. **Preview:** show totals for new, updated, unchanged (same or older `updated_at`), and
   invalid rows; list validation errors; allow cancel or confirm.
5. **Commit:** in one SQLite transaction insert/update valid entries (and categories) using
   last-write-wins by `updated_at`, append outbox rows, and report a result summary.
6. **Export:** query active entries (and the categories they need) in the selected scope, write
   the versioned CSV, and share it through the platform share sheet.

The CSV codec, version upgrader, validator, and preview computation are pure Dart and unit
tested; file picking and sharing are thin service wrappers around plugins.

---

## 11. Testing strategy

| Area | Approach |
| --- | --- |
| Domain use cases | Unit tests with mocked repositories (`mocktail`), including entry validation, `UpdateEntry` no-op, category name validation, filtering, and the seven-day summary. |
| Dashboard calculations | Pure unit tests for the seven-day window, bounds, daily buckets, and totals/net. |
| Repositories | Unit tests against temporary SQLite via `sqflite_common_ffi`; `EntryRepositoryImpl` change stream emits once per successful add/update/delete only after the write and never on failure. |
| Data sources | Tests through the real database wrapper using `sqflite_common_ffi`: entry kind/category checks, category joins, unique/in-use/Others rules, transactional outbox writes and rollback. |
| Migrations & backups | Tests that verify the version 1 schema/seed/indexes, create an old-version database, upgrade, verify data, force a failing upgrade and verify restore. |
| CSV codec | Planned: round-trip, reordered columns, unknown extra columns, missing required columns, bad rows, version newer/older, quoting/escaping. |
| Blocs/Cubits | `blocTest()` per handler/method covering success and failure states, including category dialogs and change-stream reload subscriptions. |
| Pages/Views | Widget tests with mocked blocs (via `MockBloc`/`MockCubit`) for key states of the entry sheet, dashboard, all entries, categories, and settings. |

Definition of done for any change: `fvm flutter analyze` clean, `fvm flutter test` green,
formatting applied.

---

## 12. Future evolution

- **Android home-screen quick-add widget (implemented, Android only):** the native widget
  accumulates quick-amount chips (`+1000`, `+500`, `+200`, `+100`, `+50`, plus `Clear`) in
  Kotlin (`QuickAddWidgetProvider` + `RemoteViews` layouts) and, on `+`, starts a headless
  Flutter engine without opening an Activity. The Dart entry point (`quickAddWidgetMain` in
  `lib/main.dart`) calls the `AddEntry` use case through the regular repository and
  database, so the entry and its outbox row are written transactionally. The feature lives
  in `lib/features/home_widget/` and is described in `docs/features/quick-add-widget.md`.
  It uses a small custom `MethodChannel` (`burrr/quick_add_widget`) rather than a
  third-party package.
- **Sync/backup:** add the outbox processor, Dio client, interceptors, and generic API handler
  as described in section 7. The outbox schema may gain columns through a new migration.
- **iOS:** the feature architecture is platform-agnostic; only plugin setup and any
  widget-specific code need platform work.
- **Web:** requires replacing the SQLite implementation behind the same repository contracts
  (for example a web SQLite build or a backend-backed source). Views and blocs stay unchanged.
- **Dashboard range selector (planned):** extend the dashboard use case/bloc with day, week,
  month, and custom ranges plus per-day summaries; keep calculations in domain code.
- **CSV data transfer (planned):** build under `lib/features/data_transfer/`, extending version 1
  with `kind` and category data before shipping (section 10).
- **Expense tracking extensions:** per-category reports, income categories, category reordering
  or colours/icons require new migrations and domain updates.
- **New entry fields:** add a migration, extend entity/model, update the CSV format with an
  upgrade step once shipped, update forms and tests.
