# Plan: expense tracking with categories

Status: **planned — no code written yet.** Revised for owner feedback:

- a dedicated **category management screen** (add, rename, delete);
- users can **edit past entries**, with `updated_at` refreshed automatically on every edit;
- **no `is_default` column** — **category id `1` is `Others`**, always the default;
- a category **cannot be deleted while any entry uses it** (including soft-deleted entries);
- no migration: there are no users yet, so the version 1 schema is edited directly.

Open questions are at the end.

---

## Goal

Let the doctor record money going **out** as well as money coming in, group expenses by category,
manage those categories on their own screen, and edit past entries.

### In scope

- One `entries` table holds both income and expense rows, distinguished by `kind`.
- Expense categories stored in a new `expense_categories` table with integer ids.
- Built-in category **Others** with fixed **id = 1**; no `is_default` column anywhere.
- Category management screen reachable from Settings: list, add, rename, delete.
- Categories in use by any entry cannot be deleted; Others can never be renamed or deleted.
- Users can add a category inline while recording an expense too.
- Users can edit past entries by tapping them (dashboard recent list and All entries page):
  amount, kind, category, date/time, payment mode, and note.
- Every edit sets `updated_at` to the edit time, keeps `created_at`, and appends an outbox
  `upsert` in the same transaction.
- Dashboard and entry lists show income and expenses together with neutral wording.
- No schema migration: schema version stays 1.

### Out of scope (this pass)

- Deleting entries (editing is in; entry deletion is still not built).
- Income categories, filters, per-category reports, custom date ranges.
- CSV export/import (still unimplemented; when built it will need `kind` and category fields).
- An expense switch in the Android quick-add home screen widget (it stays income-only).
- Sync networking; the existing outbox seam also covers category and edit writes.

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
- Category existence/active state is also verified inside the save/update transaction (section 3).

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
- Any row in `entries` with `category_id = <id>` — **including soft-deleted entries** — blocks
  deletion. The transaction counts references and rejects with the number of entries using the
  category.
- No references → **soft delete** (`deleted_at = updated_at = now`) and an outbox `delete` row in
  the same transaction. The category disappears from lists and pickers.

### `sync_outbox`

- Entry add: `entity_type = entry`, `operation = upsert`.
- Entry edit: `entity_type = entry`, `operation = upsert`, with `created_at = updated_at` of the
  edit.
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
- Rename `IncomeEntry` to a neutral name such as `MoneyEntry` (proposed) because it now represents
  both income and expense rows. It gains `kind` and nullable `categoryId` (int). The rename
  touches imports and tests only; the `entries` table and `EntryRepository` keep their names.

### Category repository and data source

`ExpenseCategoryRepository`:

- `getAll()` → active categories ordered by `id ASC` (Others first).
- `add({required String name, required DateTime now})` → inserts, returns the created
  `ExpenseCategory` with its new autoincrement id.
- `rename({required int id, required String name, required DateTime now})`.
- `delete({required int id, required DateTime now})`.
- Failure behavior for delete-in-use: the data source counts entries (`SELECT COUNT(*) FROM
  entries WHERE category_id = ?`) inside the transaction; if greater than zero it rejects with
  enough information for the UI to show "used by N entries". A dedicated exception/failure (or an
  explicit blocked result) is used so the screen can show a specific message instead of the
  generic validation message.

Rules applied before/inside the data layer:

- Name: trimmed; non-empty; max length `InputLimits.maxCategoryNameLength` (40); case-insensitive
  unique among active categories (including Others).
- Add: writes row + outbox `upsert` in one transaction. Timestamps from the injected clock.
- Rename: id 1 rejected; active category required; same name rules; only `name`, `updated_at`
  change; outbox `upsert` in the same transaction. Entry rows keep only `category_id`, so they
  automatically display the new name.
- Delete: id 1 rejected; in-use check as above; otherwise soft delete + outbox `delete` in the
  same transaction.

### Entry use cases

- `AddEntry` gains optional parameters:
  - `EntryKind kind = EntryKind.income`
  - `int? categoryId`
- New `UpdateEntry`:
  - takes the original entry id (plus `createdAt` from the stored entry) and the edited fields:
    `amount`, `occurredAt`, `kind`, `categoryId`, `paymentMode`, `note`;
  - validates exactly like `AddEntry`: amount > 0, note rules, income → `categoryId` null,
    expense → `categoryId` required;
  - sets `updatedAt = clock()` on **every** successful edit (even if no field value changed);
    keeps `id`, `createdAt`, `deletedAt` unchanged;
  - data source updates the row (`WHERE id = ? AND deleted_at IS NULL`) and appends an outbox
    `upsert` row in the same transaction; if no active row was updated, returns a failure;
  - category existence/active state is checked in the same transaction for expense rows;
  - soft-deleted entries cannot be edited (not visible and the update matches no row).
- `UpdateEntry` needs the original `createdAt`; the form already holds the tapped entry object
  from the list. If the row is gone, the update fails cleanly and the screen reloads.
- Existing callers (`AddQuickEntry`, the entry form) keep working because `kind` defaults to
  income.
- Lists need category names: entry list queries (all, recent, in-range) `LEFT JOIN
  expense_categories` and return the category name alongside the entry so tiles can show it and
  renames appear immediately. Entry rows themselves store only `category_id`.

### Dashboard calculations

Replace the income-only calculation with an income/expense/net summary for the same 7-day window:

- Per-day values: `income`, `expense`, `net` (`income - expense`) for each of the 7 local days,
  zero-filled for empty days.
- Totals across the window: total income, total expenses, net.
- Proposed: evolve `GetLastSevenDaysIncome` / `DailyIncome` into `GetLastSevenDaysSummary` /
  `DailySummary` (or add income + expense fields to the existing types) so the chart and cards
  read from one result.

---

## 3. Entry form (add and edit)

The same bottom sheet handles adding and editing: `showEntryFormSheet(context, {MoneyEntry?
entry})`. Passing an entry opens edit mode.

### What the user sees

1. At the top: an **Income / Expense** segmented toggle, defaulting to **Income** for new entries
   and pre-selected from the entry when editing.
2. When **Income** is selected, the category section is hidden.
3. When **Expense** is selected, a **Category** section appears:
   - a new expense defaults to **Others** (`id = 1`) right away (no wait for the list);
   - the user picks another active category from loaded categories;
   - a **+ New category** action opens a small name dialog (the same dialog reused by the
     management screen). Saving stores the category, adds it to the chooser, and selects it.
4. **Edit mode:**
   - all fields are prefilled: amount, kind, category, date/time, payment mode, note;
   - title and save button read "Edit entry" / "Update entry" (from `AppStrings`);
   - saving calls `UpdateEntry`; `updated_at` becomes the current time;
   - the sheet closes with `true`; the screen that opened it reloads and shows "Entry updated".
5. While saving, the form locks as today.

### Bloc design

Keep the existing single `EntryFormState` with status enum + `copyWith`, extended with:

- `kind` (default income);
- `categoryId` (int?, default `1` when switching a new entry to expense);
- `categories` list and category-load status (`loading` / `loaded` / `failure`);
- validation flags (amount missing, category missing, category name error);
- editing context (`editingEntry` or at least `isEditing` + original id/createdAt);
- optionally the last-created category id so the dialog knows to close.

Dependencies: `AddEntry`, `UpdateEntry`, `GetExpenseCategories`, `AddExpenseCategory`.

Events:

- `EntryFormStarted` — loads categories when the sheet opens (also initializes edit mode if the
  sheet was opened with an entry).
- `EntryFormKindChanged` — income → expense selects Others if no valid category is selected;
  expense → income clears `categoryId` and category errors.
- `EntryFormCategoryChanged` — selects a category.
- `EntryFormCategoryCreated` — runs `AddExpenseCategory`, updates the list and selection, or
  records a validation/failure state for the dialog.
- Retry event for category loading (for example `EntryFormCategoriesRetried` or by re-adding
  `EntryFormStarted` if the bloc ignores it while editing — keep one handler).
- `EntryFormSubmitted` — calls `AddEntry` for new entries and `UpdateEntry` for edits.

Behavior rules:

- Because Others has fixed id `1`, switching a new entry to Expense selects `categoryId = 1`
  immediately. If category loading fails, the form still shows Retry in the picker, but the user
  can save an expense under Others; editing an existing expense keeps its existing category id.
- Saving an expense always requires a non-null `categoryId`; the data layer verifies it exists
  and is active.
- Editing an entry does not reset `created_at`; `updated_at` comes from the clock.
- No business logic or string literals live in widgets; the add-category dialog is a thin view.

### Add-category dialog rules (shared by form and management screen)

- Name is trimmed; blank names are rejected.
- Maximum length from `InputLimits.maxCategoryNameLength`.
- Case-insensitive duplicates are rejected, including "Others".
- On success: entry form selects the new category; management screen adds it to the list.
- The dialog itself only collects the name and shows the error passed from the bloc; creation
  logic stays in the blocs/use cases. Because both features use it, it can live in
  `lib/core/widgets/` as a presentational dialog that returns the entered text.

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
   show inline messages/dialogs from `AppStrings`.

### Bloc design

`ExpenseCategoriesBloc` (per-screen, created by `ExpenseCategoriesPage` via `getIt`; Page
provides, View consumes):

- Events: `ExpenseCategoriesStarted`, `ExpenseCategoryAdded(name)`,
  `ExpenseCategoryRenamed(id, name)`, `ExpenseCategoryDeleted(id)`, plus a retry/load event.
- State: status enum (`initial`, `loading`, `success`, `failure`), `categories` list, `failure`,
  and per-action outcome state (for example dialog error for validation, delete-blocked message
  with entry count) so the View knows whether a dialog stays open or closes.
- All loading/adding/renaming/deleting goes through the four use cases; failures are reported with
  `addError` and mapped to `AppStrings` messages.

---

## 5. Dashboard, entry lists, and edit entry points

### Dashboard

- Three summary figures for the last 7 days: **Income**, **Expenses**, **Net** (proposed;
  confirm in open questions).
- The chart shows two series — income and expense — with a legend, instead of income only
  (proposed; alternative is a single net line).
- **Recent entries** (renamed from "Recent payments") shows the latest 3 active entries of both
  kinds:
  - income: current payment-mode icon, amount formatted as today;
  - expense: distinct icon/colour, amount with a minus sign (`-৳500`), and the category name
    alongside the payment mode / note.
- Empty state becomes "No entries yet".
- **Tapping any row opens the edit form prefilled.** After a successful edit the dashboard reloads
  and shows "Entry updated". The `+` FAB flow stays add-only and shows "Entry saved".

### All entries page

- Lists both income and expense rows with the same row treatment as the dashboard.
- Title becomes "All entries".
- **Tapping a row opens the edit form.** On return, the list reloads (`AllEntriesDataRequested`)
  and shows "Entry updated".

### Money formatting

- Extend `MoneyFormatter` with explicit signed helpers for display (for example expense → `-৳500`
  or signed formatting by kind) instead of inlining `-` in widgets. Amounts in storage stay
  positive whole Taka; kind decides sign in totals and display.
- Do not rely on colour alone to distinguish income from expense: icons and `+`/`-` signs carry
  the meaning too.

### Strings

- All new labels (Income, Expense, Category, New category, Expense categories, Add category,
  Rename, Delete, default marker, edit/update labels, category-in-use message, summary labels,
  validation messages, etc.) go in `AppStrings` first.
- Existing payment-centric strings are updated or replaced; widgets/blocs stay literal-free.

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
  → success → sheet closes → DashboardDataRequested → cards/chart/recent refresh
```

### Editing a past entry

```text
User taps a recent/all-entries row → open EntryFormSheet(entry: tappedEntry)
  → EntryFormStarted (prefilled state, categories loaded)
User changes amount/kind/category/time/mode/note → Save (Update entry)
  → EntryFormSubmitted → UpdateEntry(...)
      → validates same rules as AddEntry
      → EntryLocalDataSource.updateEntry (one transaction)
          → verify category active (expense)
          → UPDATE entries SET ... , updated_at = now
                WHERE id = ? AND deleted_at IS NULL
          → INSERT sync_outbox (entry, upsert, created_at = updated_at)
  → success → sheet closes with true
  → Dashboard/AllEntries reloads entries → shows "Entry updated"
```

### Managing categories

```text
Settings → Expense categories → ExpenseCategoriesPage → ExpenseCategoriesStarted
  → GetExpenseCategories → list rendered (Others first, locked)

Add:    "Add category" → name dialog → ExpenseCategoryAdded(name)
          → AddExpenseCategory → validate → transaction:
                INSERT expense_categories (auto id ≥ 2)
                INSERT sync_outbox (expense_category, upsert)
          → list updates; dialog closes

Rename: row edit → dialog prefilled → ExpenseCategoryRenamed(id, name)
          → RenameExpenseCategory → validate (id != 1, unique, length)
          → transaction: UPDATE name, updated_at; outbox upsert
          → list updates; entries/lists show new name

Delete: row delete → confirm → ExpenseCategoryDeleted(id)
          → DeleteExpenseCategory:
                if id == 1 → rejected
                count entries WHERE category_id = id
                if count > 0 → rejected, UI shows "used by N entries"
                else → transaction: deleted_at = updated_at = now; outbox delete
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
| User adds "Others" or "others" | Rejected as duplicate with an inline validation message. |
| User adds "Food" then "food" | Rejected as duplicate (case-insensitive unique rule). |
| Category name blank / spaces only | Validation message; nothing written. |
| Category name over 40 characters | Validation message; dialog stays open. |
| Renaming Others or deleting Others | Rejected; Others has no edit/delete action and repository rules back it up. |
| Deleting a category used by active entries | Rejected; category stays; message says how many entries use it. |
| Deleting a category used only by soft-deleted entries | Rejected too (all rows count); category stays. |
| Deleting an unused user category | Soft-deleted + outbox `delete`; disappears from management list and pickers. |
| Category load fails when the form opens | Picker shows Retry; income and expense-under-Others still save (Others id is fixed); editing keeps existing category id. |
| Category DB write fails from dialog | Dialog stays open with the mapped failure message; no entry is saved. |
| Switching Expense → Income in the form | Category selection and errors clear; saved entry has `category_id = NULL`. |
| Editing income → expense | Category required; defaults to Others if none selected. |
| Editing an expense and changing category | `updated_at` refreshed; outbox `upsert` appended in same transaction. |
| Editing an entry with no field changed | Still updates `updated_at` and appends an outbox `upsert` row. |
| Editing an entry that was deleted elsewhere/missing | Update matches no active row → failure shown; sheet stays or caller reloads. |
| Entry + outbox writes | Always in the same transaction; if the entry update fails, no outbox row is added and vice versa. |
| Category in-use check + delete | Count and delete happen in one transaction. |
| Charts/totals with only expenses or no entries | Zero-fill empty days; net can be negative and is displayed correctly. |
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

New (entries edits):

- `lib/features/entries/domain/entities/entry_kind.dart`
- `lib/features/entries/domain/usecases/update_entry.dart`
- Matching tests under `test/features/entries/...`.

Changed:

- `lib/core/database/database_migrations.dart`, `database_tables.dart`
- `lib/core/constants/app_strings.dart`, `input_limits.dart`
- `lib/core/sync/sync_outbox.dart`
- `lib/core/utils/money_formatter.dart`
- `lib/core/error/exceptions.dart`, `failures.dart`, `repository/base_repository.dart`,
  `utils/failure_messages.dart` (only if needed for the category-in-use failure)
- `lib/core/di/injection.dart`
- `lib/app/router/app_router.dart`, `app_routes.dart`
- `lib/features/settings/presentation/views/settings_view.dart` (Expense categories tile)
- `lib/features/entries/domain/entities/income_entry.dart` (renamed) and every reference
- `lib/features/entries/domain/usecases/add_entry.dart`
- `lib/features/entries/data/models/entry_model.dart`
- `lib/features/entries/data/datasources/entry_local_data_source.dart`
- `lib/features/entries/data/repositories/entry_repository_impl.dart`
- `lib/features/entries/domain/repositories/entry_repository.dart`
- `lib/features/entries/presentation/bloc/entry_form_*`
- `lib/features/entries/presentation/pages/entry_form_sheet.dart`
- `lib/features/entries/presentation/views/entry_form_view.dart`
- `lib/features/entries/presentation/bloc/all_entries_*`, `all_entries_view.dart`,
  `entry_payment_tile.dart`
- `lib/features/dashboard/domain/...` (summary types)
- `lib/features/dashboard/presentation/bloc/dashboard_*`, `dashboard_view.dart`,
  `weekly_income_chart.dart`, `recent_payment_tile.dart`
- `lib/features/home_widget/domain/usecases/add_quick_entry.dart` (only if the rename requires it)
- Existing tests and helpers touched by the entity rename / edit flow.

Docs to update **when implemented** (not now):

- `README.md` — schema section (entries columns, expense_categories table, id 1 = Others), edit
  behavior, product scope.
- `docs/architecture.md` — new `expense_categories` feature, entity names, schema, dashboard
  summary, edit flow.
- `docs/features/add-entry-flow.md` — new toggle, category picker, add-category dialog, edit mode,
  update flow.
- `docs/features/dashboard.md` — summary cards, two-series chart, mixed recent entries, tap to
  edit.
- `docs/features/expenses.md` (new) — plain-language walkthrough for expenses, categories and
  category management.
- `AGENTS.md` — current schema summary and feature layout once the new schema ships.

---

## 9. Testing plan

A change is not done until `fvm flutter analyze` is clean and `fvm flutter test` passes.

- **Database/migrations:** version stays 1; `entries` has `kind` + `category_id` + constraints;
  `expense_categories` exists with indexes and **no `is_default` column**; Others seed row has
  `id = 1`, `name = 'Others'`; a new category gets id ≥ 2; duplicate active names rejected
  case-insensitively; inserting expense without category rejected by constraint.
- **Category data source/repository:** add writes row + outbox `upsert`; duplicate/blank/long
  names rejected; rename updates name + `updated_at` + outbox upsert, Others and inactive ids
  rejected; delete writes `deleted_at` + outbox `delete`; delete blocked when active entries
  exist; delete blocked when only soft-deleted entries exist; delete blocked for Others; list
  ordered by id and excludes soft-deleted rows.
- **Entry data layer:** insert stores kind/category; edit updates fields, refreshes `updated_at`,
  keeps `created_at`, appends outbox `upsert` (created_at = updated_at) in same transaction;
  edit of soft-deleted/missing row fails; category must exist/active for expenses; list queries
  return category names and reflect renames; transaction rollback on failure.
- **Use cases:** `AddEntry` income/expense rules; `UpdateEntry` validation, `updated_at` from
  injected clock, `created_at` preserved; category add/rename/delete validation and protection.
- **Entry form bloc (`blocTest` + mocktail):** start/load categories, load failure/retry, kind
  change selection rules (new expense defaults to Others id 1; income clears), category change,
  category created success/duplicate/invalid/failure, submit add income/expense, submit edit
  calls `UpdateEntry`, zero amount, saving lock, edit mode prefill.
- **Entry form view tests:** toggle switches category section; Others preselected; new-category
  dialog opens, validates, closes on success, stays open on error; edit mode shows prefilled
  values and "Update entry"; save still locks the form.
- **Category management screen tests:** bloc tests for load/add/rename/delete success & failures,
  in-use block; view tests for list rendering, Others locked, add/rename dialogs, delete
  confirmation/blocked message, loading/error/retry.
- **Dashboard:** summary use case (income, expense, net, per-day buckets, zero-fill, negative net,
  boundaries); bloc refresh/failure; view shows cards, two series, mixed recent rows with signed
  amounts and category; tapping a row opens edit and reloads after update.
- **All entries:** both kinds render with category names; signed formatting; empty/error/loading
  states; tap row opens edit; reload after update.
- **Settings/router:** Expense categories tile navigates to the new route.
- **Home widget:** `AddQuickEntry` still saves income; existing tests stay green after renames.
- **Widget/format helpers:** signed money formatting tests.

---

## 10. Effort estimate

| Slice | Rough effort |
| --- | --- |
| Schema v1 + category table + entry edit data layer + models/data sources + tests | 1.5–2 days |
| Domain: category use cases (add/rename/delete protection), `EntryKind`, `AddEntry`, `UpdateEntry`, dashboard summary + tests | 1.5–2 days |
| `expense_categories` feature + management screen + Settings route + tests | 2–2.5 days |
| Entry form: toggle, category picker, inline add, edit mode/prefill/update + tests | 2–2.5 days |
| Dashboard + all-entries: summary cards, two-series chart, signed rows, category names, tap-to-edit/refresh + tests | 1.5–2 days |
| Strings, DI, docs, full analyze + test run + manual device check | 1 day |
| **Total** | **~9–12 focused developer-days (about 5–6 agent sessions)** |

Optional additions if wanted later:

- Delete entries (soft delete + outbox `delete`, UI + tests): +1–1.5 days.
- Expense toggle in the home screen widget: +0.5–1 day (Kotlin + Dart + manual phone checks).
- Filters / per-category breakdown / custom date ranges: +1–3 days.

---

## 11. Suggested implementation order

1. Schema version 1 update: `entries` columns/constraints/index, `expense_categories` table +
   indexes + Others seed (id 1, no `is_default`); update constants and database tests.
2. `expense_categories` feature: entity, model, local data source (add/rename/delete protection,
   soft delete, outbox), repository, use cases, DI, unit tests.
3. Entries data/domain: `EntryKind`, `MoneyEntry` rename, `AddEntry` updates, `UpdateEntry` +
   data source update/list joins + outbox, repository, DI, unit tests.
4. `expense_categories` presentation: bloc/event/state + view/pages + shared name dialog + tests;
   Settings tile + `/settings/expense-categories` route.
5. Entry form: bloc/state/events for kind, categories, inline add, edit mode/update + tests; view
   toggle, picker, dialog, prefilled edit mode.
6. Dashboard summary use case + chart/cards/recent rows + tap-to-edit/refresh; all-entries list +
   tap-to-edit/refresh; tests.
7. Run format, analyze, full tests; update README, architecture docs, feature walkthroughs, and
   AGENTS schema summary; mark this plan implemented.

---

## 12. Open questions, answered by developer

1. **Dashboard layout:** recommended = Income / Expenses / Net cards + a two-line income/expense
   chart. 
2. **Entry deletion:** editing, deleting is now in scope; 
3. **Category management entry point:** Settings → Expense categories 
4. **Entity rename:** OK to rename `IncomeEntry` to `MoneyEntry` 
