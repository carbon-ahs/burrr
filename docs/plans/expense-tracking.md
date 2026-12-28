# Plan: expense tracking with categories

Status: **implemented (2026-12-27).** Code, tests, and feature docs are in place; the walkthroughs
live in `docs/features/add-entry-flow.md`, `docs/features/expenses.md`,
`docs/features/dashboard.md`, and `docs/features/settings.md`. This plan is kept as the design
record. It was updated with the owner's answers from the previously open questions (section 12):

- a dedicated **category management screen** (add, rename, delete);
- users can **edit and delete past entries** by tapping them; an edit refreshes `updated_at`
  only when at least one field value changed (a no-op save writes nothing and keeps `created_at`
  and `updated_at`), and every delete is a soft delete plus an outbox `delete` row in the same
  transaction;
- **no `is_default` column** — **category id `1` is `Others`**, always the default;
- a category **cannot be deleted while any entry uses it** (including soft-deleted entries);
- dashboard summary = **Income / Expenses / Net** cards plus a **two-line income/expense chart**;
- `IncomeEntry` is renamed to **`MoneyEntry`**;
- no migration: there are no users yet, so the version 1 schema is edited directly.

All open questions are now decided (section 12). Bloc/Cubit work follows the installed bloc
skill (`.agents/skills/bloc`); Dart 3.8 means **classic constructors** (primary constructors
are not available).

---

## Goal

Let the doctor record money going **out** as well as money coming in, group expenses by
category, manage those categories on their own screen, edit or delete past entries, and see
income, expenses, and net on the dashboard.

### In scope

- One `entries` table holds both income and expense rows, distinguished by `kind`.
- Expense categories stored in a new `expense_categories` table with integer ids.
- Built-in category **Others** with fixed **id = 1**; no `is_default` column anywhere.
- Category management screen reachable from Settings: list, add, rename, delete.
- Categories in use by any entry cannot be deleted; Others can never be renamed or deleted.
- Users can add a category inline while recording an expense too.
- Users can edit past entries by tapping them (dashboard recent list and All entries page):
  amount, kind, category, date/time, payment mode, and note.
- Users can delete past entries: a destructive **Delete entry** action in the edit sheet,
  guarded by a confirmation dialog. Deletion is a soft delete (`deleted_at` + `updated_at`)
  with an outbox `delete` row in the same transaction.
- Every edit that changes at least one field value sets `updated_at` to the edit time, keeps
  `created_at`, and appends an outbox `upsert` in the same transaction. Saving with no field
  value changed is a no-op: no database write, `updated_at` stays as it was, and no outbox row
  is appended.
- Dashboard shows income and expenses together: Income / Expenses / Net summary cards and a
  two-line (income and expense) chart; entry lists show signed amounts and category names.
- No schema migration: schema version stays 1.

### Out of scope (this pass)

- Income categories, filters, per-category reports, custom date ranges.
- CSV export/import (still unimplemented; when built it will need `kind` and category fields).
- An expense switch in the Android quick-add home screen widget (it stays income-only).
- Sync networking; the existing outbox seam also covers category, edit, and delete writes.
- Restoring deleted entries (no undo snackbar; deleted rows stay soft-deleted in the database).

### Important consequence of skipping the migration

The database schema version stays at **1**. Any phone or emulator that already has Burrr
installed with the old schema will not run `onCreate` again, so its database will be missing the
new column/table. Before installing the new build on such a device, **uninstall Burrr or clear
its app data once**. Fresh installs and all tests are unaffected.

---

## 1. Database

### `entries` (edit version 1 directly)

Existing columns stay as they are. Add:

| Column | Type | Notes |
| --- | --- | --- |
| `kind` | `TEXT NOT NULL DEFAULT 'income'` | `'income'` or `'expense'`; existing inserts without `kind` default to income |
| `category_id` | `INTEGER NULL` | `NULL` for income; references `expense_categories.id` for expenses |

Integrity rules:

- `CHECK (kind IN ('income', 'expense'))`.
- `CHECK ((kind = 'income' AND category_id IS NULL) OR (kind = 'expense' AND category_id IS NOT NULL))`.
- Index `idx_entries_category_id` on `category_id`.
- Category existence/active state is also verified inside the save/update transaction (section 2).
- Deleting an entry needs no new column: it uses the existing `deleted_at` and `updated_at`
  columns.

### New `expense_categories` table

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` | `1` is reserved for Others; user categories start at `2` |
| `name` | `TEXT NOT NULL` | Display name |
| `created_at` | `INTEGER NOT NULL` | Milliseconds since epoch |
| `updated_at` | `INTEGER NOT NULL` | Milliseconds since epoch; refreshed on rename |
| `deleted_at` | `INTEGER NULL` | Soft delete marker; `NULL` while active |

There is **no `is_default` column**. "Others is the default" is expressed by its fixed id:

- `ExpenseCategory.othersId = 1` is a domain constant.
- The list is ordered by `id ASC`, so Others always appears first.
- The UI treats id `1` as the built-in default (for example a lock/pin marker).

Seed row (part of the version 1 creation statements):

- `id = 1`, `name = 'Others'`, `created_at = 0`, `updated_at = 0`, `deleted_at = NULL`.
- The seed does **not** append a `sync_outbox` row.
- Others is protected by domain and data rules: it can never be renamed, deleted, or duplicated.
- The next user-created category gets id `2` from `AUTOINCREMENT`.

Indexes:

- Case-insensitive unique names among active categories:
  `CREATE UNIQUE INDEX idx_expense_categories_name ON expense_categories (name COLLATE NOCASE) WHERE deleted_at IS NULL`.
  This rejects duplicates such as `Food` and `food`.
- Active lookups filter `deleted_at IS NULL`.

Deletion rule (enforced in one transaction):

- Others (`id = 1`) → always rejected.
- Any row in `entries` with `category_id = <id>` — **including soft-deleted entries** (a deleted
  entry stays as a row with `deleted_at` set and keeps its `category_id`) — blocks deletion.
  The transaction counts references and rejects with the number of entries using the category.
- No references → **soft delete** (`deleted_at = updated_at = now`) and an outbox `delete` row in
  the same transaction. The category disappears from lists and pickers.

### `sync_outbox`

- Entry add: `entity_type = entry`, `operation = upsert`.
- Entry edit: `entity_type = entry`, `operation = upsert`, with `created_at = updated_at` of the
  edit.
- Entry delete: `entity_type = entry`, `operation = delete`, with
  `created_at = updated_at = deleted_at` of the delete.
- Category add/rename: `entity_type = expense_category`, `operation = upsert`.
- Category delete: `entity_type = expense_category`, `operation = delete`.
- `SyncEntityType` gains `expenseCategory = 'expense_category'`.
- `sync_outbox.entity_id` is `TEXT`, so an integer category id is stored as text (for example
  `'2'`). Integer category ids are local; if multi-device sync is added later, category ids will
  need mapping between devices.

---

## 2. Domain and data

### Feature split

With its own management screen, categories become their own feature. `entries` may depend on
`expense_categories` **domain only** (never its data or presentation).

```text
lib/features/expense_categories/
  domain/
    entities/expense_category.dart
    repositories/expense_category_repository.dart
    usecases/get_expense_categories.dart
    usecases/add_expense_category.dart
    usecases/rename_expense_category.dart
    usecases/delete_expense_category.dart
  data/
    models/expense_category_model.dart
    datasources/expense_category_local_data_source.dart
    repositories/expense_category_repository_impl.dart
  presentation/
    bloc/expense_categories_event.dart
    bloc/expense_categories_state.dart
    bloc/expense_categories_bloc.dart
    pages/expense_categories_page.dart
    views/expense_categories_view.dart
    widgets/                  # category row, add/rename/delete dialogs
```

### Entities

- `EntryKind { income, expense }` in
  `lib/features/entries/domain/entities/entry_kind.dart`.
- `ExpenseCategory { id (int), name, createdAt, updatedAt, deletedAt }` extending `Equatable`.
  `static const int othersId = 1;` and `bool get isOthers => id == othersId;`.
- Rename `IncomeEntry` to `MoneyEntry`: it now represents both income and expense rows. It gains
  `kind` and nullable `categoryId` (int). Amounts stay positive whole Taka; `kind` decides the
  sign in totals and display. Read models also carry a nullable `categoryName` filled from the
  category join (writes never persist it). The rename touches imports and tests only; the
  `entries` table and `EntryRepository` keep their names.

### Category repository and data source

`ExpenseCategoryRepository`:

- `getAll()` → active categories ordered by `id ASC` (Others first).
- `add({required String name, required DateTime now})` → inserts, returns the created
  `ExpenseCategory` with its new autoincrement id.
- `rename({required int id, required String name, required DateTime now})`.
- `delete({required int id, required DateTime now})`.

Failure behavior:

- Delete-in-use: the data source counts entries
  (`SELECT COUNT(*) FROM entries WHERE category_id = ?`) inside the delete transaction; if
  greater than zero it rejects with `CategoryInUseException(entryCount)`. The repository maps it
  to a dedicated `CategoryInUseFailure` carrying `entryCount` (included in `props`), so the UI
  can show a specific message instead of the generic validation message.
- Missing/not-active renames, protected Others edits, and invalid names throw
  `ValidationException` → `ValidationFailure`.
- `BaseRepository.execute` and `failureMessage()` both switch exhaustively over the sealed
  exception/failure hierarchies; adding the new types means updating both switches.
  `failureMessage(CategoryInUseFailure)` returns `AppStrings.categoryInUse(entryCount)`.

Rules (use cases validate the name format; the data layer enforces uniqueness, protection, and
existence inside the transaction):

- Use cases own the injected clock and pass `now` to the repository. Name format: trimmed;
  non-empty; max length `InputLimits.maxCategoryNameLength` (40); format violations return
  `ValidationFailure` without calling the repository.
- Case-insensitive uniqueness among active categories (including Others) is checked inside the
  write transaction and throws a clear `ValidationException` → `ValidationFailure`; the partial
  unique index is the DB backstop.
- Add: writes row + outbox `upsert` in one transaction. Timestamps from the injected clock.
- Rename: id 1 rejected; active category required; same name rules; only `name`, `updated_at`
  change; outbox `upsert` in the same transaction. Entries are not re-saved: they keep their own
  `updated_at` and `category_id`, and automatically display the new name via the list join.
- Delete: id 1 rejected; in-use check as above; otherwise soft delete + outbox `delete` in the
  same transaction.

### Entry use cases

- `AddEntry` gains optional parameters:
  - `EntryKind kind = EntryKind.income`
  - `int? categoryId`
  - Validation: income requires `categoryId == null`; expense requires a non-null `categoryId`.
- New `UpdateEntry`:
  - returns `Either<Failure, MoneyEntry>`: the updated entry when written, or the original entry
    when nothing changed;
  - takes the original `MoneyEntry` (for `id`, `createdAt`, `deletedAt` and change detection)
    and the edited fields: `amount`, `occurredAt`, `kind`, `categoryId`, `paymentMode`, `note`;
  - validates exactly like `AddEntry`: amount > 0, note rules, income → `categoryId` null,
    expense → `categoryId` required;
  - compares the normalized edited values with the original entry: amount, `occurredAt` (same
    instant / epoch milliseconds), kind, categoryId, paymentMode, and note (both normalized:
    trimmed; blank becomes null);
    - **all equal → no-op:** return `Right(original)` immediately without calling
      `EntryRepository.update`; `updated_at` is not refreshed and no outbox row is appended;
    - **at least one differs:** set `updatedAt = clock()` (even if only one field changed),
      keep `id`, `createdAt`, `deletedAt` unchanged, and call `repository.update(updatedEntry)`;
  - repository `update(updatedEntry)` → data source transaction:
    1. expense: verify the category exists and is active (`deleted_at IS NULL`);
    2. `UPDATE entries SET amount, occurred_at, kind, category_id, payment_mode, note, updated_at
       WHERE id = ? AND deleted_at IS NULL`;
    3. if 0 rows matched → throw `EntryNotFoundException` (no outbox row);
    4. append an outbox `upsert` row with `created_at = updatedAt`.
  - Soft-deleted entries cannot be edited.
- New `DeleteEntry`:
  - `call({required String id})`; clock injected like `AddEntry`, so it is testable;
  - calls `EntryRepository.delete(id: id, deletedAt: now)`;
  - data source transaction:
    1. `UPDATE entries SET deleted_at = ?, updated_at = ? WHERE id = ? AND deleted_at IS NULL`;
    2. if 0 rows matched → throw `EntryNotFoundException` (no outbox row);
    3. append an outbox `delete` row with `created_at = now`;
  - returns `Either<Failure, Unit>`. Soft-deleted entries keep their `category_id`, so category
    in-use checks (which count all rows) continue to see them, and they disappear from every
    read query and cannot be edited or deleted again.
- Failure types: add `EntryNotFoundException` → `EntryNotFoundFailure` for a missing or
  already-deleted entry on update/delete; `failureMessage(EntryNotFoundFailure)` returns
  `AppStrings.entryNotFound`. Update the sealed switches in `BaseRepository` and
  `failureMessage()`.
- Existing callers (`AddQuickEntry`, the entry form) keep working because `kind` defaults to
  income.
- Lists need category names: entry list queries (all, recent, in-range) `LEFT JOIN
  expense_categories` on `entries.category_id = expense_categories.id` and return the category
  name alongside the entry so tiles can show it and renames appear immediately. Entry rows
  themselves store only `category_id`.

### Dashboard calculations

Decided (section 12): replace the income-only calculation with an income/expense/net summary
for the same 7-day window:

- Per-day values: `income`, `expense`, `net` (`income - expense`) for each of the 7 local days,
  zero-filled for empty days.
- Totals across the window: total income, total expenses, net.
- Evolve `GetLastSevenDaysIncome` / `DailyIncome` into `GetLastSevenDaysSummary` /
  `DailySummary` (with the period totals alongside the 7 day rows) so the chart and cards read
  from one result. Amounts per bucket stay positive; net can be negative.

---

## 3. Entry form (add, edit, and delete)

The same bottom sheet handles adding, editing, and deleting:
`showEntryFormSheet(context, {MoneyEntry? entry})`. Passing an entry opens edit mode. The sheet
pops with an `EntryFormResult?`: `saved` (new entry), `updated` (edit), `deleted` (delete), or
`null` when dismissed. Callers reload and show the matching confirmation only for a non-null
result.

### What the user sees

1. At the top: an **Income / Expense** segmented toggle, defaulting to **Income** for new entries
   and pre-selected from the entry when editing.
2. When **Income** is selected, the category section is hidden.
3. When **Expense** is selected, a **Category** section appears:
   - a new expense defaults to **Others** (`id = 1`) right away (no wait for the list);
   - the user picks another active category from loaded categories;
   - a **+ New category** action opens a small name dialog (the same dialog reused by the
     management screen). Saving stores the category, adds it to the chooser, selects it, and
     closes the dialog; validation/database errors keep the dialog open.
4. **Edit mode:**
   - all fields are prefilled: amount, kind, category, date/time, payment mode, note;
   - title and save button read "Edit entry" / "Update entry" (from `AppStrings`);
   - a destructive **Delete entry** action is shown (edit mode only);
   - saving calls `UpdateEntry`; if any field value changed, `updated_at` becomes the current
     time, otherwise nothing is written; the sheet closes with `EntryFormResult.updated`; the
     screen that opened it reloads and shows "Entry updated".
5. **Deleting:**
   - tapping **Delete entry** opens a confirmation dialog (title/message, Cancel and Delete);
   - Cancel closes only the dialog and changes nothing;
   - confirming calls `DeleteEntry`; while deleting, the form locks like saving;
   - success closes the sheet with `EntryFormResult.deleted`; the calling screen reloads and
     shows "Entry deleted";
   - failure keeps the sheet open and shows the mapped failure message.
6. While saving or deleting, the form locks as today and ignores edit events.

### Bloc design

Keep the existing single `EntryFormState` with status enum + `copyWith` (the fields stay
visible while loading categories, submitting, deleting, and after a failure). Extend it with:

- `kind` (default income);
- `categoryId` (`int?`, default `1` when switching a new entry to expense);
- `categories` list, `categoryLoadStatus` (`loading` / `loaded` / `failure`),
  `categoryLoadFailure`;
- category-creation dialog state: `categoryDialogStatus` (`idle` / `submitting` / `success` /
  `failure`) and `categoryCreationFailure`, so the dialog knows whether to stay open or close;
- validation flags: `showAmountError`, `showCategoryError`;
- `status` enum gains `deleting` (`editing`, `submitting`, `deleting`, `success`, `failure`);
- `result` (`EntryFormResult?`; set on success to `saved`, `updated`, or `deleted`) so the View
  pops with it and bloc tests can assert it;
- editing context: the original `MoneyEntry? editingEntry` (provides id, createdAt, current
  kind/category/time/mode/note).

Dependencies: `AddEntry`, `UpdateEntry`, `DeleteEntry`, `GetExpenseCategories`,
`AddExpenseCategory`. No bloc-to-bloc dependency: categories for the form are loaded/created
through those use cases, not by reading `ExpenseCategoriesBloc`.

Events (sealed + Equatable, named `BlocSubject + Noun + VerbPastTense`):

- `EntryFormStarted` — loads categories when the sheet opens and initializes edit mode if the
  sheet was opened with an entry (prefills state, keeps the original entry). Runs once.
- `EntryFormKindChanged` — income → expense selects Others (`1`) if no valid category is
  selected; expense → income clears `categoryId`, category errors, and `showCategoryError`.
- `EntryFormCategoryChanged` — selects an active category and clears `showCategoryError`.
- `EntryFormCategoryDialogOpened` — resets `categoryDialogStatus` to `idle` and clears the
  previous category-creation failure before the name dialog is shown.
- `EntryFormCategoryCreated` — runs `AddExpenseCategory`, updates the list and selection, or
  records a validation/failure state for the dialog:
  - success → append the new category, select its id, status `success` (View closes dialog);
  - validation/DB failure → status `failure` with the failure kept in state (dialog stays open).
- `EntryFormCategoriesRetryRequested` — reloads categories without resetting other form fields;
  used by Retry when category loading failed.
- `EntryFormSubmitted` — validates amount (> 0) and expense category (required); calls
  `AddEntry` for new entries and `UpdateEntry` for edits; success sets `result` to `saved` or
  `updated`; failures are reported with `addError` and stored in state.
- `EntryFormDeleteRequested` — valid only in edit mode; calls `DeleteEntry` with the original
  entry id; success sets `status = success`, `result = deleted`; failures are reported with
  `addError` and stored in state.

Behavior rules:

- Because Others has fixed id `1`, switching a new entry to Expense selects `categoryId = 1`
  immediately. If category loading fails, the form still shows Retry in the picker, but the user
  can save an expense under Others; editing an existing expense keeps its existing category id.
- Saving an expense always requires a non-null `categoryId`; the data layer verifies it exists
  and is active.
- Editing an entry does not reset `created_at`; `updated_at` comes from the clock only when a
  field value actually changed. A no-op save still closes the sheet with
  `EntryFormResult.updated`, but writes nothing, leaves `updated_at` untouched, and appends no
  outbox row.
- The confirmation dialog for delete lives in the View; the bloc only receives
  `EntryFormDeleteRequested` after the user confirms.
- Every edit event clears a previous failure message and resets status to `editing`; events
  are ignored while submitting, deleting, or after success.
- Dart 3.8: use classic constructors; do not use primary constructors.
- No business logic or string literals live in widgets; the name dialog and the delete
  confirmation are thin views.

### Shared add/rename category dialog rules (form and management screen)

- Name is trimmed; blank names are rejected.
- Maximum length from `InputLimits.maxCategoryNameLength` (40).
- Case-insensitive duplicates are rejected, including "Others".
- On success: the entry form selects the new category; the management screen adds it to the
  list.
- The shared presentational dialog in `lib/core/widgets/category_name_dialog.dart` renders the
  name field, busy state, error text, and calls submit/cancel callbacks; it owns no validation
  or persistence. Each hosting feature supplies its bloc's state (for example via
  `BlocProvider.value`/`BlocListener` or equivalent) so the dialog closes on success and stays
  open on validation/failure with the mapped `AppStrings` message. All labels come from
  `AppStrings`.

---

## 4. Category management screen

### Where it lives

- Route: `/settings/expense-categories`, nested under the Settings branch in `app_router.dart`.
- Entry point: Settings page gets a new section (for example "Expenses" / "Categories") with a
  `ListTile`: **Expense categories** → opens the screen.
- Full-page `Scaffold` with AppBar back button and title "Expense categories"; no new bottom-nav
  tab.

### What the user sees

1. The list of active categories, **Others (id 1)** first, followed by user categories in id
   order.
2. Others shows a lock/default marker and has **no rename or delete actions**.
3. Each user category row has **rename** and **delete** actions (icons/menu).
4. An **Add category** button (FAB or header button) opens the shared name dialog.
5. **Rename** opens the same dialog prefilled; saving changes the display name everywhere
   (entry rows, pickers, lists) because entries reference the category by id.
6. **Delete** asks for confirmation, then:
   - if any entry uses the category (active or soft-deleted): the category stays and a clear
     message says it is used by N entries and cannot be deleted;
   - otherwise the category is soft-deleted, disappears from the list, and the next entry form
     load no longer shows it.
7. Loading and database failures show the standard loading/error/retry state; action failures
   show inline messages/dialogs from `AppStrings` (using the failure type, never raw exception
   text).

### Bloc design

`ExpenseCategoriesBloc` (per-screen, created by `ExpenseCategoriesPage` with dependencies from
`getIt`; Page provides it via `BlocProvider`, View consumes it with a `@visibleForTesting`
constructor):

- Events (`bloc/expense_categories_event.dart`): `ExpenseCategoriesStarted`,
  `ExpenseCategoriesRetryRequested`, `ExpenseCategoryAdded(name)`,
  `ExpenseCategoryRenamed(id, name)`, `ExpenseCategoryDeleted(id)`, plus
  `ExpenseCategoriesActionCleared` to reset the per-action outcome when a dialog opens/closes.
- State (`bloc/expense_categories_state.dart`): single class with status enum (`initial`,
  `loading`, `success`, `failure`), `categories` list, `failure`, and per-action outcome
  (`actionStatus`: `idle` / `submitting` / `success` / `failure`, `actionFailure`) so the View
  knows whether a dialog stays open or closes, and whether the list should update. All states
  extend `Equatable`.
- All loading/adding/renaming/deleting goes through the four use cases; success updates the
  state list in id order without a full reload. Failures are reported with `addError`, stored
  in state, and mapped by the View to `AppStrings` messages (including
  `CategoryInUseFailure` → category-in-use message with the entry count).
- Batches of events (for example open-dialog reset then add) run sequentially; tests separate
  multi-event flows with `await Future<void>.delayed(Duration.zero)` where needed.

### Bloc conventions for all new/changed blocs (bloc skill)

- Events are sealed classes extending `Equatable`; states are a single class with a status
  enum + `copyWith` (existing data remains visible during async work) and extend `Equatable`.
- `emit` only inside the owning event handler. No streams or callbacks that outlive handlers.
- Page/host creates the bloc per screen via `BlocProvider`; Views consume with
  `BlocBuilder`/`BlocListener`/`BlocSelector`, read the bloc with `context.read` in callbacks,
  and never contain business logic or string literals.
- No bloc-to-bloc dependencies.
- Tests: `blocTest()` from `package:bloc_test` + `package:mocktail` only (no `mockito`, no
  raw stream assertions); `build:` returns a fresh bloc per test; tests grouped by event name;
  widget tests use `MockBloc` and the `@visibleForTesting` View constructor.

---

## 5. Dashboard, entry lists, and edit/delete entry points

### Dashboard

- Three summary cards for the last 7 days: **Income**, **Expenses**, **Net** (decided).
- The chart shows two series — income and expense — with a legend, instead of income only
  (decided).
- **Recent entries** (renamed from "Recent payments") shows the latest 3 active entries of both
  kinds:
  - income: current payment-mode icon, amount formatted as today (with a `+` sign or neutral
    styling; sign and icon carry meaning, not colour alone);
  - expense: distinct icon, amount with a minus sign (`-৳500`), and the category name alongside
    the payment mode / note.
- Empty state becomes "No entries yet".
- **Tapping any row opens the edit form prefilled** with that entry. When the sheet closes:
  - `EntryFormResult.updated` → `DashboardDataRequested`, show "Entry updated";
  - `EntryFormResult.deleted` → `DashboardDataRequested`, show "Entry deleted";
  - `null` (dismissed) → nothing.
- The `+` FAB flow stays add-only: on `EntryFormResult.saved` → reload and "Entry saved".

### All entries page

- Lists both income and expense rows with the same row treatment as the dashboard.
- Title becomes "All entries"; empty state "No entries yet".
- **Tapping a row opens the edit form** prefilled with that entry. On `updated` or `deleted`,
  dispatch `AllEntriesDataRequested` to reload and show "Entry updated" / "Entry deleted";
  dismissed → nothing.

### Money formatting

- Keep `MoneyFormatter.format(int amount)` → `৳1,000`; add explicit signed helpers for display
  (for example `formatIncome(int)` → `+৳1,000`, `formatExpense(int)` → `-৳500`, or
  `formatSigned(amount, isNegative: ...)`) instead of inlining `-` in widgets. `core/` must
  not import feature entities, so the helper takes a primitive/boolean.
- Amounts in storage stay positive whole Taka; kind decides sign in totals and display.
- Do not rely on colour alone to distinguish income from expense: icons and `+`/`-` signs
  carry the meaning too.

### Strings

- All new labels (Income, Expense, Category, New category, Expense categories, Add category,
  Rename, Delete, Delete entry, confirmation title/message, Cancel, default marker, edit/update
  labels, updated/deleted confirmations, category-in-use message, entry-not-found message,
  summary labels, validation messages, etc.) go in `AppStrings` first.
- Existing payment-centric strings are updated or replaced; widgets/blocs stay literal-free.
- Parameterized strings (for example "Used by N entries") are `static String` methods on
  `AppStrings`.

### Home screen widget

- No behaviour change: quick-add entries are saved as **income** with no category.
- Its code should compile without edits if `AddEntry` keeps `kind` optional; only a test update
  may be needed if the entity rename touches shared fakes.
- Do not modify the currently uncommitted Kotlin widget files for this feature.

---

## 6. Main flows

### Saving a new expense with a category

```text
Dashboard FAB → EntryFormSheet → EntryFormStarted → GetExpenseCategories
  → categories loaded (picker shows them)
User taps Expense → EntryFormKindChanged → categoryId = 1 (Others) immediately
User picks "Groceries" (or adds a new category → AddExpenseCategory → outbox row)
User enters amount, taps Save → EntryFormSubmitted
  → AddEntry(kind: expense, categoryId: groceriesId, ...)
      → validates amount/note/category rules
      → EntryLocalDataSource.insertEntry (one transaction)
          → verifies category exists & active
          → INSERT entry with kind = expense, category_id = groceriesId
          → INSERT sync_outbox (entry, upsert)
  → success (result = saved) → sheet closes → DashboardDataRequested → cards/chart/recent refresh
```

### Editing a past entry

```text
User taps a recent/all-entries row → open EntryFormSheet(entry: tappedEntry)
  → EntryFormStarted (prefilled state, categories loaded)
User changes amount/kind/category/time/mode/note → Save (Update entry)
  → EntryFormSubmitted → UpdateEntry(...)
      → validates same rules as AddEntry
      → compares normalized edited values with the original entry
          • nothing differs → no-op: return original; no update, no outbox row, updated_at unchanged
          • something differs → updated_at = clock(); continue
      → EntryLocalDataSource.updateEntry (one transaction)
          → verify category active (expense)
          → UPDATE entries SET ... , updated_at = now
                WHERE id = ? AND deleted_at IS NULL
          → if 0 rows matched → EntryNotFoundFailure (no outbox row)
          → INSERT sync_outbox (entry, upsert, created_at = updated_at)
  → success (result = updated) → sheet closes with EntryFormResult.updated
  → Dashboard/AllEntries reloads entries → shows "Entry updated"
  → failure → addError, failure state shown in sheet, form editable again
```

### Deleting a past entry

```text
User taps a recent/all-entries row → open EntryFormSheet(entry: tappedEntry)
  → EntryFormStarted (prefilled state)
User taps "Delete entry" → confirmation dialog → user confirms
  → EntryFormDeleteRequested
      → status = deleting (form locked)
      → DeleteEntry(id: original id)
          → EntryRepository.delete(id, deletedAt: now)
              → EntryLocalDataSource.softDeleteEntry (one transaction):
                  UPDATE entries SET deleted_at = now, updated_at = now
                    WHERE id = ? AND deleted_at IS NULL
                  if 0 rows matched → EntryNotFoundFailure (no outbox row)
                  INSERT sync_outbox (entry, id, delete, created_at = now)
          → Right(unit) → status = success, result = deleted
          → Left(failure) → addError, status = failure, failure shown in sheet
  → success → sheet closes with EntryFormResult.deleted
  → Dashboard/AllEntries reloads (entry disappears) → shows "Entry deleted"
```

### Managing categories

```text
Settings → Expense categories → ExpenseCategoriesPage → ExpenseCategoriesStarted
  → GetExpenseCategories → list rendered (Others first, locked)

Add:    "Add category" → shared name dialog → ExpenseCategoryAdded(name)
          → AddExpenseCategory → validate → transaction:
                INSERT expense_categories (auto id ≥ 2)
                INSERT sync_outbox (expense_category, upsert)
          → list updates; dialog closes

Rename: row edit → dialog prefilled → ExpenseCategoryRenamed(id, name)
          → RenameExpenseCategory → validate (id != 1, active, unique, length)
          → transaction: UPDATE name, updated_at; outbox upsert in same transaction
          → list updates; entries/lists show new name

Delete: row delete → confirm → ExpenseCategoryDeleted(id)
          → DeleteExpenseCategory:
                if id == 1 → rejected
                transaction: count entries WHERE category_id = id (includes soft-deleted)
                if count > 0 → CategoryInUseFailure(count), category stays, UI shows
                  "used by N entries"
                else → deleted_at = updated_at = now; outbox delete
          → list updates
```

### Loading the dashboard

```text
DashboardDataRequested
  → GetLastSevenDaysSummary: entries in [start, end)
      → per-day income, expense, net + period totals
  → GetRecentEntries(limit: 3): latest entries (both kinds, with category names)
  → DashboardState holds summary + recent entries → view renders cards, chart, list
```

---

## 7. Edge cases

| Situation | Expected behaviour |
| --- | --- |
| App open, old version 1 database on a dev device | Schema is version 1 too, so no upgrade runs; uninstall/clear app data once before testing the new build. |
| Expense saved with Others untouched | Uses `category_id = 1`; no new category created. |
| User adds "Others" or "others" | Rejected as duplicate with a validation message. |
| User adds "Food" then "food" | Rejected as duplicate (case-insensitive unique rule). |
| Category name blank / spaces only | Validation message; nothing written. |
| Category name over 40 characters | Validation message; dialog stays open. |
| Renaming Others or deleting Others | Rejected; Others has no edit/delete action and domain/data rules back it up. |
| Deleting a category used by active entries | Rejected; category stays; message says how many entries use it. |
| Deleting a category used only by soft-deleted entries | Rejected too (all rows count); category stays. |
| Deleting an unused user category | Soft-deleted + outbox `delete`; disappears from management list and pickers. |
| Category load fails when the form opens | Picker shows Retry; income and expense-under-Others still save (Others id is fixed); editing keeps existing category id. |
| Category DB write fails from dialog | Dialog stays open with the mapped failure message; no entry is saved. |
| Switching Expense → Income in the form | Category selection and category errors clear; saved entry has `category_id = NULL`. |
| Editing income → expense | Category required; defaults to Others if none selected. |
| Editing an expense and changing category | `updated_at` refreshed; outbox `upsert` appended in same transaction. |
| Editing an entry with no field value changed | No-op: `UpdateEntry` returns the original entry without calling the repository; `updated_at` and `created_at` are unchanged, no outbox `upsert` is appended; the sheet closes and shows "Entry updated" as usual. |
| Changing a field and then restoring its original value before saving | Treated as no change because values are compared with the original entry at save time; no write, `updated_at` unchanged. |
| Editing the note from `null` to blank/spaces only (or back) | Note is normalized (trimmed, blank → `null`) before comparison, so it counts as no change; no write, `updated_at` unchanged. |
| Renaming a category | Only the category's `name`/`updated_at` change; entries keep their own `updated_at` and show the new name via the join. |
| Saving an income with a category id / expense without one | Rejected by domain validation and the DB CHECK constraint. |
| Saving with amount 0 | Existing amount error shown; nothing written. |
| Editing an entry that was deleted elsewhere/missing | Update matches no active row → `EntryNotFoundFailure` shown; sheet stays open, form editable; list reload (when sheet closes) drops the row. |
| Entry + outbox writes (add/update) | Always in the same transaction; if either fails, both roll back. |
| User cancels delete confirmation | Nothing happens; sheet stays in edit mode; no write. |
| User deletes an entry | Soft delete (`deleted_at = updated_at = now`) + outbox `delete` in one transaction; entry disappears from all lists; sheet closes with `EntryFormResult.deleted`; caller reloads and shows "Entry deleted". |
| Delete matches no active row (already deleted/missing) | `EntryNotFoundFailure` shown in the sheet; no outbox `delete` row. |
| Delete while submitting/deleting | Ignored; form is locked. |
| Delete write succeeds but outbox insert fails | Transaction rolls back; entry stays active; failure shown. |
| Delete twice / double-delete race | First succeeds; second matches 0 active rows → failure; exactly one outbox `delete` row. |
| Category deletion after all its entries were deleted | Still rejected: in-use count includes soft-deleted entries (owner rule). |
| Category in-use check + delete | Count and delete happen in one transaction. |
| Charts/totals with only expenses or no entries | Zero-fill empty days; net can be negative and is displayed correctly with sign. |
| Home widget quick-add | Saves income, no category, as before. |

---

## 8. Planned files

New (`expense_categories` feature + shared pieces):

- `lib/features/expense_categories/domain/entities/expense_category.dart`
- `lib/features/expense_categories/domain/repositories/expense_category_repository.dart`
- `lib/features/expense_categories/domain/usecases/get_expense_categories.dart`
- `lib/features/expense_categories/domain/usecases/add_expense_category.dart`
- `lib/features/expense_categories/domain/usecases/rename_expense_category.dart`
- `lib/features/expense_categories/domain/usecases/delete_expense_category.dart`
- `lib/features/expense_categories/data/models/expense_category_model.dart`
- `lib/features/expense_categories/data/datasources/expense_category_local_data_source.dart`
- `lib/features/expense_categories/data/repositories/expense_category_repository_impl.dart`
- `lib/features/expense_categories/presentation/bloc/expense_categories_bloc.dart`
- `lib/features/expense_categories/presentation/bloc/expense_categories_event.dart`
- `lib/features/expense_categories/presentation/bloc/expense_categories_state.dart`
- `lib/features/expense_categories/presentation/pages/expense_categories_page.dart`
- `lib/features/expense_categories/presentation/views/expense_categories_view.dart`
- `lib/features/expense_categories/presentation/widgets/` (category tile, dialogs)
- `lib/core/widgets/category_name_dialog.dart` (shared presentational name dialog)
- Matching tests under `test/features/expense_categories/...` and `test/core/widgets/...`.

New (entries edits and deletes):

- `lib/features/entries/domain/entities/entry_kind.dart`
- `lib/features/entries/domain/usecases/update_entry.dart`
- `lib/features/entries/domain/usecases/delete_entry.dart`
- Matching tests under `test/features/entries/...`.

Changed:

- `lib/core/database/database_migrations.dart`, `database_tables.dart`
- `lib/core/constants/app_strings.dart`, `input_limits.dart`
- `lib/core/sync/sync_outbox.dart`
- `lib/core/utils/money_formatter.dart`, `failure_messages.dart`
- `lib/core/error/exceptions.dart`, `failures.dart`, `repository/base_repository.dart`
  (new `CategoryInUse*` and `EntryNotFound*` types + switches)
- `lib/core/di/injection.dart`
- `lib/app/router/app_router.dart`, `app_routes.dart`
- `lib/features/settings/presentation/views/settings_view.dart` (Expense categories tile)
- `lib/features/entries/domain/entities/income_entry.dart` (renamed to `money_entry.dart`) and
  every reference
- `lib/features/entries/domain/repositories/entry_repository.dart` (`update`, `delete`)
- `lib/features/entries/domain/usecases/add_entry.dart`
- `lib/features/entries/data/models/entry_model.dart`
- `lib/features/entries/data/datasources/entry_local_data_source.dart`
- `lib/features/entries/data/repositories/entry_repository_impl.dart`
- `lib/features/entries/presentation/bloc/entry_form_*` (events, state with `EntryFormResult`,
  bloc with add/update/delete/categories)
- `lib/features/entries/presentation/pages/entry_form_sheet.dart` (accepts an entry, provides
  all use cases, returns `EntryFormResult?`)
- `lib/features/entries/presentation/views/entry_form_view.dart`
- `lib/features/entries/presentation/bloc/all_entries_*`, `all_entries_view.dart`,
  `entry_payment_tile.dart`
- `lib/features/dashboard/domain/...` (summary types instead of income-only)
- `lib/features/dashboard/presentation/bloc/dashboard_*`, `dashboard_view.dart`,
  `weekly_income_chart.dart`, `recent_payment_tile.dart`
- `lib/features/home_widget/domain/usecases/add_quick_entry.dart` (only if the rename requires
  it)
- Existing tests and helpers touched by the entity rename, row result handling, or edit/delete
  flow.

Docs to update **when implemented** (not now):

- `README.md` — schema section (entries columns, expense_categories table, id 1 = Others), edit
  and delete behavior, product scope.
- `docs/architecture.md` — new `expense_categories` feature, entity names, schema, dashboard
  summary, edit/delete flows.
- `docs/features/add-entry-flow.md` — new toggle, category picker, add-category dialog, edit
  mode, delete action/confirmation, update/delete flows.
- `docs/features/dashboard.md` — summary cards, two-series chart, mixed recent entries, tap to
  edit/delete.
- `docs/features/expenses.md` (new) — plain-language walkthrough for expenses, categories, and
  category management.
- `AGENTS.md` — current schema summary and feature layout once the new schema ships.

---

## 9. Testing plan

A change is not done until `fvm flutter analyze` is clean and `fvm flutter test` passes.

- **Database/migrations:** version stays 1; `entries` has `kind` + `category_id` + constraints
  (income/null, expense/non-null) + index; `expense_categories` exists with indexes and **no
  `is_default` column**; Others seed row has `id = 1`, `name = 'Others'`; a new category gets
  id ≥ 2; duplicate active names rejected case-insensitively; expense without category rejected
  by constraint.
- **Category data source/repository:** add writes row + outbox `upsert`; duplicate/blank/long
  names rejected; rename updates name + `updated_at` + outbox upsert, Others and inactive ids
  rejected; delete writes `deleted_at` + outbox `delete`; delete blocked when active entries
  exist; delete blocked when only soft-deleted entries exist (including after an entry is
  deleted); delete blocked for Others; list ordered by id and excludes soft-deleted rows;
  rollback when the outbox insert fails; `CategoryInUseFailure` carries the count.
- **Entry data layer:** insert stores kind/category and rejects invalid kind/category combos;
  edit updates fields, refreshes `updated_at`, keeps `created_at`, appends outbox `upsert`
  (`created_at = updated_at`) in the same transaction; edit of soft-deleted/missing row fails
  with `EntryNotFoundFailure` and appends no outbox row; the data layer is only called when a
  value changed (no-op detection is in `UpdateEntry`); category must exist/active for
  expenses; delete soft-deletes the row (`deleted_at`/`updated_at`), keeps the row and
  `category_id`, appends outbox `delete` (`created_at = deleted_at`) in the same transaction;
  delete of soft-deleted/missing row fails with `EntryNotFoundFailure` and appends no outbox
  row; delete rolls back if the outbox insert fails; reads exclude soft-deleted entries; list
  queries return category names and reflect renames.
- **Use cases:** `AddEntry` income/expense rules; `UpdateEntry` validation, no-op detection
  (unchanged amount/occurredAt instant/kind/category/paymentMode/normalized note → repository
  `update` never called, original returned with its original `updatedAt`), each single-field
  change triggers `update` with `updated_at` from the injected clock, `created_at` preserved;
  `DeleteEntry` uses injected clock and passes the id;
  category add/rename use cases trim names, reject blank/too-long names, and pass the clock;
  category delete use case passes id and clock. Others protection, uniqueness, and in-use blocks
  live in the data layer and are covered by data source tests. Unit tests mock the repository
  with `mocktail`.
- **Entry form bloc (`blocTest` + mocktail, fresh bloc in `build:`):** start/load categories,
  load failure/retry, kind change selection rules (new expense defaults to Others id 1; income
  clears), category change, category dialog opened reset, category created
  success/duplicate/invalid/failure, submit add income/expense (`result = saved`), submit edit
  calls `UpdateEntry` (`result = updated`, including a no-op edit returning the original entry),
  delete success (`result = deleted`) and failure, zero amount, missing expense category,
  saving/deleting lock, edit mode prefill.
- **Entry form view tests:** toggle switches category section; Others preselected; new-category
  dialog opens, validates, closes on success, stays open on error; edit mode shows prefilled
  values, "Update entry", and the Delete action; delete confirmation cancel/confirm; failure
  message shown; save/delete still lock the form; sheet pops with `saved`/`updated`/`deleted`.
- **Category management screen tests:** bloc tests for load/retry/add/rename/delete success &
  failures, dialog reset, in-use block with count; view tests for list rendering, Others
  locked, add/rename dialogs, delete confirmation/blocked message, loading/error/retry.
- **Dashboard:** summary use case (income, expense, net, per-day buckets, zero-fill, negative
  net, boundaries); bloc refresh/failure; view shows Income/Expenses/Net cards, two-series
  chart, mixed recent rows with signed amounts and category; tapping a row opens edit; update
  and delete results reload and show the matching confirmation; dismiss does nothing.
- **All entries:** both kinds render with category names; signed formatting; empty/error/loading
  states; tap row opens edit; reload + confirmation after update/delete.
- **Settings/router:** Expense categories tile navigates to the new route.
- **Home widget:** `AddQuickEntry` still saves income; existing tests stay green after renames.
- **Widget/format helpers:** signed money formatting tests; shared category name dialog renders
  error/busy state and sends submit/cancel callbacks.

---

## 10. Effort estimate

| Slice | Rough effort |
| --- | --- |
| Schema v1 + category table + entry edit/delete data layer + models/data sources + tests | 1.5–2 days |
| Domain: category use cases (add/rename/delete protection), `EntryKind`, `AddEntry`, `UpdateEntry`, `DeleteEntry`, dashboard summary + tests | 1.5–2 days |
| `expense_categories` feature + management screen + Settings route + tests | 2–2.5 days |
| Entry form: toggle, category picker, inline add, edit mode/prefill/update, delete action + confirmation + tests | 2.5–3 days |
| Dashboard + all-entries: summary cards, two-series chart, signed rows, category names, tap-to-edit/delete/refresh + tests | 1.5–2 days |
| Strings, DI, docs, full analyze + test run + manual device check | 1 day |
| **Total** | **~10–12.5 focused developer-days (about 6 agent sessions)** |

Optional additions if wanted later:

- Undo-delete snackbar + restore (restore use case + outbox `upsert`): +0.5–1 day.
- Expense toggle in the home screen widget: +0.5–1 day (Kotlin + Dart + manual phone checks).
- Filters / per-category breakdown / custom date ranges: +1–3 days.

---

## 11. Suggested implementation order

1. Schema version 1 update: `entries` columns/constraints/index, `expense_categories` table +
   indexes + Others seed (id 1, no `is_default`); update constants, outbox entity type, failure
   types, and database tests.
2. `expense_categories` feature: entity, model, local data source (add/rename/delete protection,
   soft delete, outbox), repository, use cases, DI, unit tests.
3. Entries data/domain: `EntryKind`, `MoneyEntry` rename, `AddEntry` updates, `UpdateEntry`,
   `DeleteEntry`, data source update/soft-delete/list joins + outbox, repository, DI, unit
   tests.
4. `expense_categories` presentation: bloc/event/state + view/pages + shared name dialog +
   tests; Settings tile + `/settings/expense-categories` route.
5. Entry form: bloc/events/state for kind, categories, inline add, edit mode, update, delete and
   `EntryFormResult` + tests; view toggle, picker, dialogs, prefilled edit mode, delete
   confirmation.
6. Dashboard summary use case + chart/cards/recent rows + tap-to-edit/delete/refresh;
   all-entries list + tap-to-edit/delete/refresh; tests.
7. Run format, analyze, full tests; update README, architecture docs, feature walkthroughs, and
   AGENTS schema summary; mark this plan implemented.

---

## 12. Decisions (previously open questions, answered by developer)

1. **Dashboard layout:** Income / Expenses / Net cards + a two-line income/expense chart.
2. **Entry deletion:** in scope. Delete lives in the edit sheet behind a confirmation dialog;
   soft delete + outbox `delete` in one transaction; callers reload and show "Entry deleted".
3. **Category management entry point:** Settings → Expense categories.
4. **Entity rename:** `IncomeEntry` → `MoneyEntry` approved.
