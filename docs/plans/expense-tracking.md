# Plan: expense tracking with categories

Status: **planned — no code written yet.** Open questions are listed at the end.

## Goal

Let the doctor record money going **out** as well as money coming in, and group expenses by
category. Income stays effortless and uncategorised; expenses get a category, with a built-in
**Others** default.

### In scope

- One `entries` table holds both income and expense rows, distinguished by `kind`.
- Expense categories stored in a new `expense_categories` table.
- Built-in default category **Others**, seeded when the database is created.
- The user can add new expense categories while recording an expense.
- Dashboard and entry lists show income and expenses together with neutral wording.
- No schema migration: there are no users yet, so the version 1 schema is edited directly.

### Out of scope (this pass)

- Editing/deleting entries (does not exist yet even for income).
- Renaming/deleting categories and a separate category-management screen.
- Income categories, filters, per-category reports, custom date ranges.
- CSV export/import (still unimplemented; when built it will need `kind` and category fields).
- An expense switch in the Android quick-add home screen widget (it stays income-only).
- Sync networking; the existing outbox seam is kept working for category writes too.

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
| `category_id` | `TEXT NULL` | `NULL` for income; references `expense_categories.id` for expenses |

Integrity rules:

- `CHECK (kind IN ('income', 'expense'))`.
- `CHECK ((kind = 'income' AND category_id IS NULL) OR (kind = 'expense' AND category_id IS NOT NULL))`.
- Index on `category_id` for future category queries.
- Category existence is also checked in the save transaction (see section 3).

### New `expense_categories` table

| Column | Type | Notes |
| --- | --- | --- |
| `id` | `TEXT PRIMARY KEY` | UUID v4 for user-created rows; fixed built-in ID for Others |
| `name` | `TEXT NOT NULL` | Display name |
| `is_default` | `INTEGER NOT NULL DEFAULT 0` | `1` only for Others |
| `created_at` | `INTEGER NOT NULL` | Milliseconds since epoch |
| `updated_at` | `INTEGER NOT NULL` | Milliseconds since epoch |
| `deleted_at` | `INTEGER NULL` | Reserved for future soft delete; `NULL` while active |

Indexes:

- Case-insensitive unique names among active categories:
  `CREATE UNIQUE INDEX idx_expense_categories_name ON expense_categories (name COLLATE NOCASE) WHERE deleted_at IS NULL`.
  This rejects duplicates such as `Food` and `food`.
- Only one default category:
  `CREATE UNIQUE INDEX idx_expense_categories_single_default ON expense_categories (is_default) WHERE is_default = 1`.

Seed row (part of the version 1 creation statements):

- Fixed ID constant for Others (for example `00000000-0000-4000-8000-000000000001`).
- `name = 'Others'`, `is_default = 1`, timestamps `0` (a system row, not a user action).
- The seed does **not** append a `sync_outbox` row.
- Others is protected in domain rules: it can never be deleted, renamed, or duplicated.

### `sync_outbox`

- Entry writes are unchanged: `entity_type = entry`, `operation = upsert`.
- A user-created category appends a row with `entity_type = expense_category`,
  `operation = upsert` in the same SQLite transaction as the category insert.
- `SyncEntityType` gains `expenseCategory = 'expense_category'`.

---

## 2. Domain and data

Categories belong to the existing `entries` feature (they are entry metadata), so there is no new
feature folder, route, or page.

### Entities

- `EntryKind { income, expense }` in
  `lib/features/entries/domain/entities/entry_kind.dart`.
- `ExpenseCategory` (id, name, isDefault, createdAt, updatedAt, deletedAt) extending `Equatable`
  in `lib/features/entries/domain/entities/expense_category.dart`.
- Rename `IncomeEntry` to a neutral name such as `MoneyEntry` (proposed) because it now represents
  both income and expense rows. The entity gains `kind` and nullable `categoryId`. The rename
  touches imports and tests only; the `entries` table and repository keep their names.

### Repository and data sources

- `ExpenseCategoryRepository` (domain contract):
  - `getAll()` → active categories ordered with the default (Others) first, then by name.
  - `add(ExpenseCategory category)`.
- `ExpenseCategoryLocalDataSource`, `ExpenseCategoryModel`, `ExpenseCategoryRepositoryImpl`
  following the same patterns as entries.
- `EntryLocalDataSource.insertEntry` writes the new `kind` and `category_id` columns, keeps the
  entry + outbox transaction, and for expense entries verifies the category exists and is active
  inside the same transaction (throws `ValidationException` if not).

### Use cases

- `GetExpenseCategories` → `Future<Either<Failure, List<ExpenseCategory>>>`.
- `AddExpenseCategory({required String name})` → trims, rejects empty names, rejects names longer
  than a new `InputLimits.maxCategoryNameLength` (40), rejects case-insensitive duplicates
  (including "Others"), then creates the UUID/timestamps and saves it. Returns the created
  `ExpenseCategory` so the form can select it.
- `AddEntry` gains optional parameters:
  - `EntryKind kind = EntryKind.income`
  - `String? categoryId`
  Rules:
  - income → `categoryId` must be null;
  - expense → `categoryId` is required and must refer to an active category;
  - amount > 0 and note limits stay unchanged.
- Existing callers (`AddQuickEntry`, the entry form) keep working because `kind` defaults to
  income.

### Dashboard calculations

Replace the income-only calculation with an income/expense/net summary for the same 7-day window:

- Per-day values: `income`, `expense`, `net` (`income - expense`) for each of the 7 local days,
  zero-filled for empty days.
- Totals across the window: total income, total expenses, net.
- Proposed: evolve `GetLastSevenDaysIncome` / `DailyIncome` into `GetLastSevenDaysSummary` /
  `DailySummary` (or add income + expense fields to the existing types) so the chart and cards
  read from one result.

---

## 3. Entry form UI and state

The form remains the same bottom sheet; it gains an expense mode.

### What the user sees

1. At the top: an **Income / Expense** segmented toggle, defaulting to **Income**.
2. When **Income** is selected, the form looks and behaves as it does today.
3. When **Expense** is selected, a **Category** section appears above the amount:
   - categories load from SQLite; **Others** is preselected by default;
   - the user picks another category;
   - a **+ New category** action opens a small dialog with a name field and Save/Cancel.
4. Saving the new category:
   - validates and stores it (with its outbox row);
   - adds it to the chooser and selects it immediately;
   - on error (blank, too long, duplicate) keeps the dialog open and shows the message inline.
5. While saving, the form locks as today. Labels such as the sheet title and save button adapt
   to the selected kind using strings from `AppStrings`.

### Bloc design

Keep the existing single `EntryFormState` with status enum + `copyWith`, extended with:

- `kind` (default income);
- `categoryId`;
- `categories` list, category-load status (`loading` / `loaded` / `failure`);
- category validation flags (for example missing category, category name error);
- optionally the last-created category id so the dialog knows to close.

New events (naming follows the bloc skill):

- `EntryFormStarted` — loads categories when the sheet opens.
- `EntryFormKindChanged` — switching to expense selects the default category (or keeps a valid
  current selection); switching to income clears the category and category errors.
- `EntryFormCategoryChanged` — selects a category.
- `EntryFormCategoryCreated` — runs `AddExpenseCategory`, updates the list and selection, or
  records a validation/failure state for the dialog.
- Retry for category loading when the first load failed.

Behavior rules:

- Categories are loaded through `GetExpenseCategories`; failures use the shared failure-message
  mapping and offer Retry.
- Saving an expense requires a selected category; saving is blocked with an inline message if
  categories are not available.
- No business logic or string literals live in widgets; the add-category dialog is a thin view
  dispatching events.

### Add-category dialog rules

- Name is trimmed; blank names are rejected.
- Maximum length from `InputLimits.maxCategoryNameLength`.
- Case-insensitive duplicates are rejected, including "Others".
- New category is selected after creation; "Others" stays the default only (never replaced).

---

## 4. Dashboard and entry lists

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

### All entries page

- Lists both income and expense rows with the same row treatment as the dashboard.
- Rename title to "All entries".

### Money formatting

- Extend `MoneyFormatter` with an explicit signed helper for display (for example
  `formatExpense` → `-৳500` / signed formatting) instead of inlining `-` in widgets. Amounts in
  storage stay positive whole Taka; kind decides the sign in totals and display.
- Do not rely on colour alone to distinguish income from expense: icons and `+`/`-` signs carry
  the meaning too.

### Strings

- All new labels (Income, Expense, Category, New category, Categories, All entries, Recent
  entries, No entries yet, total labels, validation messages) go in `AppStrings` first.
- Existing payment-centric strings are updated or replaced; widgets/blocs stay literal-free.

### Home screen widget

- No behaviour change: quick-add entries are saved as **income** with no category.
- Its code should compile without edits if `AddEntry` keeps `kind` optional; only a test update
  may be needed if the entity rename touches shared fakes.
- Do not modify the currently uncommitted Kotlin widget files for this feature.

---

## 5. Main flows

### Saving an expense with a category

```text
Dashboard FAB → EntryFormSheet → EntryFormStarted → GetExpenseCategories
  → categories loaded, Others preselected
User taps Expense → EntryFormKindChanged → Others selected (if not already)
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

### Adding a category

```text
"+ New category" → dialog → name entered → EntryFormCategoryCreated
  → AddExpenseCategory(name)
      → trim, length, duplicate checks
      → ExpenseCategoryLocalDataSource.add (transaction)
          → INSERT expense_categories
          → INSERT sync_outbox (expense_category, upsert)
  → new category returned → added to state list and selected
```

### Loading the dashboard

```text
DashboardDataRequested
  → GetLastSevenDaysSummary: entries in [start, end)
      → per-day income, expense, net + period totals
  → GetRecentEntries(limit: 3): latest entries (both kinds)
  → DashboardState holds summary + recent entries → view renders cards, chart, list
```

---

## 6. Edge cases

| Situation | Expected behaviour |
| --- | --- |
| App open, old version 1 database on a dev device | Schema is version 1 too, so no upgrade runs; uninstall/clear app data once before testing the new build. |
| Expense saved with "Others" untouched | Uses the built-in category ID; no new category created. |
| User adds "Others" or "others" | Rejected as duplicate with an inline validation message. |
| User adds "Food" then "food" | Rejected as duplicate (case-insensitive unique rule). |
| Category name blank / spaces only | Validation message; nothing written. |
| Category name over 40 characters | Validation message; dialog stays open. |
| Category load fails when the form opens | Category area shows an error with Retry; income still saves; expense save is blocked until a category is available. |
| Category DB write fails | Dialog stays open with the mapped failure message; no entry is saved. |
| Switching Expense → Income | Category selection and errors clear; saved entry has `category_id = NULL`. |
| Income submitted while categories are loaded | `category_id` stays null even if a category was previously selected. |
| Category missing/deleted at save time | Transaction fails validation; entry and outbox are not written. |
| Database fails mid-save | Entry and outbox roll back together; form shows failure and stays editable. |
| Charts/totals with only expenses or no entries | Zero-fill empty days; net can be negative and is displayed correctly. |
| Home widget quick-add | Saves income, no category, as before. |

---

## 7. Planned files

New:

- `lib/features/entries/domain/entities/entry_kind.dart`
- `lib/features/entries/domain/entities/expense_category.dart`
- `lib/features/entries/domain/repositories/expense_category_repository.dart`
- `lib/features/entries/domain/usecases/get_expense_categories.dart`
- `lib/features/entries/domain/usecases/add_expense_category.dart`
- `lib/features/entries/data/models/expense_category_model.dart`
- `lib/features/entries/data/datasources/expense_category_local_data_source.dart`
- `lib/features/entries/data/repositories/expense_category_repository_impl.dart`
- `lib/features/entries/presentation/widgets/entry_kind_selector.dart` (or similar)
- `lib/features/entries/presentation/widgets/expense_category_picker.dart` (or similar)
- `lib/features/entries/presentation/widgets/add_category_dialog.dart` (or similar)
- Matching tests under `test/features/entries/...` and dashboard test updates.

Changed:

- `lib/core/database/database_migrations.dart`, `database_tables.dart`
- `lib/core/constants/app_strings.dart`, `input_limits.dart`
- `lib/core/sync/sync_outbox.dart`
- `lib/core/utils/money_formatter.dart`
- `lib/core/di/injection.dart`
- `lib/features/entries/domain/entities/income_entry.dart` (renamed) and every reference
- `lib/features/entries/domain/usecases/add_entry.dart`
- `lib/features/entries/data/models/entry_model.dart`
- `lib/features/entries/data/datasources/entry_local_data_source.dart`
- `lib/features/entries/presentation/bloc/entry_form_*`
- `lib/features/entries/presentation/views/entry_form_view.dart`
- `lib/features/entries/presentation/bloc/all_entries_*`, `all_entries_view.dart`,
  `entry_payment_tile.dart`
- `lib/features/dashboard/domain/...` (summary types)
- `lib/features/dashboard/presentation/bloc/dashboard_*`, `dashboard_view.dart`,
  `weekly_income_chart.dart`, `recent_payment_tile.dart`
- `lib/features/home_widget/domain/usecases/add_quick_entry.dart` (only if the rename requires it)
- Existing tests and helpers touched by the entity rename.

Docs to update **when implemented** (not now):

- `README.md` — schema section (entries columns, expense_categories table, default Others),
  product scope, and the note that data transfer is still unimplemented.
- `docs/architecture.md` — entity names, dashboard summary, category data flow, schema section.
- `docs/features/add-entry-flow.md` — new toggle, category picker, add-category dialog, flows.
- `docs/features/dashboard.md` — summary cards, two-series chart, mixed recent entries.
- `docs/features/expenses.md` (new) — plain-language walkthrough for the expense feature.
- `AGENTS.md` — current schema summary once the new schema ships.

---

## 8. Testing plan

A change is not done until `fvm flutter analyze` is clean and `fvm flutter test` passes.

- **Database/migrations:** version stays 1; `entries` has `kind` + `category_id` and constraints;
  `expense_categories` exists with indexes; Others seed row exists with `is_default = 1`;
  inserting an expense without a category is rejected by the constraint.
- **Models/data sources:** `EntryModel` round-trips kind/category; expense insert writes entry +
  outbox in one transaction; missing/deleted category rolls back both; category insert writes its
  own outbox row; duplicate names rejected; category ordering puts Others first.
- **Use cases:** `AddEntry` income/expense rules and validation; `AddExpenseCategory` trim, empty,
  max length, duplicate, "Others" protection, success; `GetExpenseCategories` pass-through and
  failure.
- **Entry form bloc (`blocTest` + mocktail):** start/load categories, load failure/retry, kind
  change selection rules, category change, category created success/duplicate/invalid/failure,
  submit income (category null), submit expense (category required), zero amount, saving lock.
- **Entry form view tests:** toggle switches category section; Others preselected; new-category
  dialog opens, validates, closes on success, stays open on error; save still locks the form.
- **Dashboard:** summary use case (income, expense, net, per-day buckets, zero-fill, negative net,
  boundaries); bloc refresh/failure; view shows cards, two series, mixed recent rows with signed
  amounts and category.
- **All entries:** both kinds render; signed formatting; empty/error/loading states.
- **Home widget:** `AddQuickEntry` still saves income; existing tests stay green after renames.
- **Widget/format helpers:** signed money formatting tests.

---

## 9. Effort estimate

| Slice | Rough effort |
| --- | --- |
| Schema + category table/data source/repository + models + tests | 1–1.5 days |
| Domain: `EntryKind`, `ExpenseCategory`, category use cases, `AddEntry`, summary totals + tests | 1–1.5 days |
| Entry form: toggle, category picker, add-category dialog, bloc/state/events + tests | 1.5–2 days |
| Dashboard + all-entries updates, signed formatting, summary cards, chart + tests | 1–1.5 days |
| Strings, DI, docs, full analyze + test run | 0.5–1 day |
| **Total** | **~5–8 focused developer-days (about 3–4 agent sessions)** |

Optional additions if wanted later:

- Edit / delete entries: +1–2 days (not built yet even for income).
- Rename / delete categories + Settings management screen: +1–2 days.
- Expense toggle in the home screen widget: +0.5–1 day (Kotlin + Dart + manual phone checks).
- Filters / per-category breakdown / custom date ranges: +1–3 days.

---

## 10. Suggested implementation order

1. Schema version 1 update: new `entries` columns/constraints, `expense_categories` table +
   indexes + Others seed; update constants and tests.
2. Data/domain: `EntryKind`, `ExpenseCategory`, models, data source, repository, use cases,
   `AddEntry` rules, `AddQuickEntry` compatibility, DI registrations, unit tests.
3. Rename entity to `MoneyEntry` (if confirmed) and update references/tests.
4. Entry form: bloc events/state/handlers + `blocTest`s; view toggle, category picker, add-category
   dialog + widget tests; strings first.
5. Dashboard summary use case + chart/summary cards/recent rows; all-entries list + tile updates;
   tests.
6. Run format, analyze, full tests; update README, architecture docs, feature walkthroughs; mark
   this plan implemented.

---

## 11. Open questions

1. **Dashboard layout:** recommended = Income / Expenses / Net cards + a two-line income/expense
   chart. Confirm, or prefer a single net line?
2. **Edit/delete entries:** currently missing even for income. Include in this pass, or keep as a
   separate next slice?
3. **Category management:** adding only inside the entry form for now (recommended), or also a
   Settings → Categories screen with rename/delete in this pass?
4. **Entity rename:** OK to rename `IncomeEntry` to `MoneyEntry` (or another preferred name)
   across code and tests?
