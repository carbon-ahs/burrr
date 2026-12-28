# Feature walkthrough: expenses and categories

This document explains, in plain language, how Burrr records money going out and how expense
categories work. It covers the expense half of the entry form, the **Expense categories** screen
under Settings, and the inline **New category** dialog inside the entry sheet.

> Status: implemented. Editing and deleting entries are described in
> `docs/features/add-entry-flow.md`; the dashboard's Income / Expenses / Net summary and
> two-line chart are described in `docs/features/dashboard.md`.

---

## 1. What the user sees

### Recording an expense

1. Tap **+** on the dashboard (or tap an existing entry to edit it).
2. In the bottom sheet, the **Income / Expense** segmented button starts from the saved default
   entry type (Settings → **Entry form**; **Expense** for a first-time user). With **Expense**
   selected, the **Category** dropdown and a **New category** button are visible.
3. A new expense starts with **Others** selected. The dropdown lists `Others` plus every active
   user category.
4. Choosing **New category** opens a dialog titled **Add category** with one **Category name**
   field and **Cancel** / **Save** actions.
   - On success the dialog closes, the new category is selected in the form, and the expense can
     be saved.
   - On failure the dialog stays open and shows a mapped error message under the field; the typed
     name remains so the user can fix it.
5. Saving an expense requires a positive amount and a selected category. Income entries never have
   a category.
6. Expense rows in the dashboard recent list show a `-৳500` amount in the error color plus the
   category name, note if present, payment mode, and date/time; expense rows in the All entries
   list show the signed amount and date/time. Income rows show `+৳1,000` in the primary color.

### Managing categories

1. On the **Settings** tab, a new **Expenses** section holds an **Expense categories** tile with
   the subtitle "Add, rename, or delete categories". Tapping it pushes
   `/settings/expense-categories`.
2. The **Expense categories** screen lists active categories ordered by id (so **Others** is first,
   followed by user categories in creation order).
3. **Others** has a lock icon and no edit/delete buttons; it cannot be renamed or deleted.
4. Every other row has a rename button (pencil) and a delete button (trash).
   - **Rename** opens the same name dialog titled **Rename category**, prefilled with the current
     name.
   - **Delete** opens a confirmation dialog titled **Delete category?**. Confirming soft-deletes
     the category and removes it from the list.
   - If any entry still references the category, the delete dialog stays open and shows
     "Used by N entry/entries and cannot be deleted."
5. The floating **Add category** button opens the name dialog. A newly added category appears in
   the list immediately.

---

## 2. The pieces and where they live

The feature follows `docs/architecture.md`: presentation → domain ← data.

| File | Role |
| --- | --- |
| `lib/features/expense_categories/domain/entities/expense_category.dart` | Pure Dart entity with `id`, `name`, timestamps, `deletedAt`, `othersId = 1`, `isOthers`. |
| `lib/features/expense_categories/domain/repositories/expense_category_repository.dart` | Contract: `getAll`, `add`, `rename`, `delete`, all returning `Either<Failure, ...>`. |
| `lib/features/expense_categories/domain/usecases/get_expense_categories.dart` | Loads active categories. |
| `lib/features/expense_categories/domain/usecases/add_expense_category.dart` | Validates the trimmed name (non-empty, max 40 characters) and passes the injected clock. |
| `lib/features/expense_categories/domain/usecases/rename_expense_category.dart` | Validates the new name and passes id, name, and clock. |
| `lib/features/expense_categories/domain/usecases/delete_expense_category.dart` | Passes id and clock to the repository. |
| `lib/features/expense_categories/data/models/expense_category_model.dart` | Maps SQLite rows ↔ `ExpenseCategory`; inserts omit `id` so autoincrement assigns ≥ 2. |
| `lib/features/expense_categories/data/datasources/expense_category_local_data_source.dart` | Owns category SQL: active list, insert, rename, soft delete, protected **Others**, case-insensitive active-name uniqueness, in-use count, and outbox rows in the same transaction. |
| `lib/features/expense_categories/data/repositories/expense_category_repository_impl.dart` | Extends `BaseRepository`; converts exceptions to `Failure`s. |
| `lib/features/expense_categories/presentation/bloc/expense_categories_event.dart` | Sealed events: `ExpenseCategoriesStarted`, `ExpenseCategoriesRetryRequested`, `ExpenseCategoryAdded`, `ExpenseCategoryRenamed`, `ExpenseCategoryDeleted`, `ExpenseCategoriesActionCleared`. |
| `lib/features/expense_categories/presentation/bloc/expense_categories_state.dart` | One state class: list status (`initial`/`loading`/`success`/`failure`), categories, list failure, and per-dialog `actionStatus` (`idle`/`submitting`/`success`/`failure`) with `actionFailure`. |
| `lib/features/expense_categories/presentation/bloc/expense_categories_bloc.dart` | Handles load/retry/add/rename/delete; updates the list on success, emits failure states and reports errors with `addError`. |
| `lib/features/expense_categories/presentation/pages/expense_categories_page.dart` | Creates `ExpenseCategoriesBloc` from DI and starts loading. |
| `lib/features/expense_categories/presentation/views/expense_categories_view.dart` | Renders the list, loading/error/retry states, FAB, name dialog host, and delete confirmation host. |
| `lib/features/expense_categories/presentation/widgets/expense_category_tile.dart` | One category row: name plus lock for Others, or rename/delete icons. |
| `lib/core/widgets/category_name_dialog.dart` | Shared presentational add/rename dialog used by the category screen and the entry form; owns only text input, busy spinner, error text, and callbacks. |
| `lib/features/entries/presentation/bloc/entry_form_*` | Entry form holds the loaded categories, selected `categoryId`, category load status, category creation dialog state, and validates that an expense has a category. |
| `lib/features/entries/data/datasources/entry_local_data_source.dart` | When saving an expense, verifies the category exists and is active inside the insert/update transaction; list queries LEFT JOIN `expense_categories` for `category_name`. |
| `lib/features/settings/presentation/views/settings_view.dart` | Adds the **Expenses** section and tile to push `/settings/expense-categories`. |
| `lib/app/router/app_router.dart` / `app_routes.dart` | Nests the categories route under `/settings` in the Settings branch. |
| `lib/core/database/database_migrations.dart` | Schema version 1 creates `expense_categories`, seeds `Others` (id 1, timestamps 0, no outbox row), and adds the partial unique name index. |
| `lib/core/error/exceptions.dart` / `failures.dart` | `CategoryInUseException(entryCount)` → `CategoryInUseFailure(entryCount)`; `EntryNotFoundException` → `EntryNotFoundFailure`. |
| `lib/core/utils/failure_messages.dart` | Maps `CategoryInUseFailure` to `AppStrings.categoryInUse(count)` and other failures to their generic messages. |
| `lib/core/constants/app_strings.dart` / `input_limits.dart` | All labels/messages plus `maxCategoryNameLength = 40`. |
| `lib/core/di/injection.dart` | Registers the data source, repository, use cases, and bloc factory. |
| `lib/core/sync/sync_outbox.dart` | Adds `SyncEntityType.expenseCategory = 'expense_category'`. |

---

## 3. Flow 1 — loading categories on the management screen

```text
User opens Settings → Expense categories (/settings/expense-categories)
  → ExpenseCategoriesPage creates ExpenseCategoriesBloc and adds ExpenseCategoriesStarted
  → GetExpenseCategories → ExpenseCategoryRepositoryImpl → ExpenseCategoryLocalDataSource
      → SELECT * FROM expense_categories WHERE deleted_at IS NULL ORDER BY id ASC
  → Right(categories) → state status success, categories list
  → View renders the rows (Others first with a lock icon)
  → Left(failure) → addError(failure), state status failure → error view with Retry
```

The Retry button adds `ExpenseCategoriesRetryRequested`, which runs the same load again.

---

## 4. Flow 2 — adding and renaming a category

```text
User taps Add category (or the pencil on a row)
  → View clears any previous action result (ExpenseCategoriesActionCleared)
  → CategoryNameDialog opens (empty for add, prefilled for rename)
  → User types a name and taps Save
  → ExpenseCategoryAdded(name) or ExpenseCategoryRenamed(id, name)
  → ExpenseCategoriesBloc validates via Add/RenameExpenseCategory use case:
        - trims the name
        - rejects blank names and names longer than 40 characters (ValidationFailure)
        - passes the injected clock to the repository
  → ExpenseCategoryLocalDataSource transaction:
        - _ensureActiveCategory (rename): category must exist and not be soft-deleted
        - Others (id 1) is rejected for rename
        - _ensureUniqueName: rejects a case-insensitive match among active categories
          (soft-deleted names are allowed to be reused)
        - INSERT or UPDATE name + updated_at (rename keeps created_at)
        - INSERT sync_outbox (expense_category, id as text, upsert, now)
  → Right: bloc updates the list, actionStatus = success → dialog host pops the dialog
  → Left: addError(failure), actionStatus = failure, actionFailure kept → dialog stays open
          and shows failureMessage(failure) under the field
```

The entry form's **New category** dialog follows the same use case and data path, but keeps its
own `categoryDialogStatus`/`categoryCreationFailure` in `EntryFormState`. On success the new
category is appended to the form's category list, selected as the current expense category, and
the dialog closes.

---

## 5. Flow 3 — deleting a category

```text
User taps the trash icon on a non-Others row
  → Confirmation dialog opens: "Delete category?" / Cancel / Delete
  → User taps Delete → ExpenseCategoryDeleted(id)
  → ExpenseCategoriesBloc sets actionStatus = submitting (dialog buttons disabled/spinner)
  → DeleteExpenseCategory → repository → ExpenseCategoryLocalDataSource transaction:
        - Others (id 1) is rejected
        - _ensureActiveCategory verifies the row is active
        - SELECT COUNT(*) FROM entries WHERE category_id = ?   (includes soft-deleted rows)
        - if count > 0 → throw CategoryInUseException(count)
        - otherwise UPDATE deleted_at = updated_at = now
        - INSERT sync_outbox (expense_category, id as text, delete, now)
  → Right: bloc removes the row, actionStatus = success → dialog closes
  → Left: addError(failure); CategoryInUseFailure(count) is shown in the dialog as
          "Used by N entry/entries and cannot be deleted."; other failures show their mapped text
```

A soft-deleted category keeps its row and id so old entries still point at it. Because the delete
guard counts **all** entry rows—including soft-deleted entries—deleting an entry does not free its
category for deletion.

---

## 6. How the entry form uses categories

- On `EntryFormStarted`, the bloc loads categories with `GetExpenseCategories`. While loading, the
  expense section shows a thin progress bar if the list is empty; if loading fails it shows
  "Could not load categories" with a **Retry** button that adds
  `EntryFormCategoriesRetryRequested` without resetting the rest of the form.
- Switching Income → Expense keeps an existing valid category; otherwise it selects **Others** (id
  1). Switching Expense → Income clears `categoryId` and the category validation error.
- `EntryFormCategoryChanged` is accepted only while editing an expense and only for a valid active
  category id (Others or one in the loaded list).
- Submitting an expense with no category shows "Choose an expense category" and does not call
  `AddEntry`/`UpdateEntry`.
- Saving an expense re-checks the category in `EntryLocalDataSource._ensureExpenseCategory` inside
  the write transaction, so a category deleted or made inactive between load and save surfaces as a
  validation failure.
- `EntryFormView` renders the category dropdown for expenses and adds the category section's load
  retry / new-category button. All labels come from `AppStrings`.

---

## 7. Edge cases already handled

| Situation | Behavior |
| --- | --- |
| Blank name after trimming | `ValidationException`/`ValidationFailure`; dialog stays open with the mapped message. |
| Name longer than 40 characters | Same validation failure; no database write. |
| Duplicate active name with different case (e.g. `food` when `Food` exists) | Rejected by data-source check (case-insensitive); partial unique index is a second guard. |
| Reusing a soft-deleted category's name | Allowed. |
| Renaming or deleting **Others** (id 1) | Rejected with a validation failure. UI also hides edit/delete controls for Others. |
| Renaming/deleting a missing or soft-deleted category | Validation failure shown in the dialog. |
| Deleting a category referenced by active entries | Blocked; `CategoryInUseFailure(count)` shown in dialog. |
| Deleting a category referenced only by soft-deleted entries | Still blocked; the count includes soft-deleted rows. |
| Database failure during load/add/rename/delete | Bloc calls `addError` and emits failure state; view shows the mapped message and keeps existing data visible. |
| Outbox insert fails while writing a category | The same transaction rolls back the category row change too. |
| User dismisses a dialog while submitting | Cancel/delete buttons and text field are disabled while busy. |
| Another action submitted while one is already running | Bloc ignores it (`isActionSubmitting`). |

---

## 8. What exactly gets stored

`expense_categories` row:

| Column | Example | Meaning |
| --- | --- | --- |
| `id` | `2` | Auto-incremented user category id (`Others` is fixed at `1`) |
| `name` | `Groceries` | Trimmed name |
| `created_at` | `1766651400000` | Creation time in ms since epoch |
| `updated_at` | `1766651400000` | Last rename time (same as created on insert) |
| `deleted_at` | `NULL` | Set to the same timestamp as `updated_at` on soft delete |

Outbox rows:

- Add: `entity_type = expense_category`, `entity_id = "2"`, `operation = upsert`.
- Rename: same, with the rename time.
- Delete: same, `operation = delete`, with the delete time.

`entries.category_id` stores the category id for expenses and stays `NULL` for income. Entry list
queries join the category name for display only; the name is not duplicated on the entry row, so a
rename is reflected everywhere immediately.

---

## 9. Tests that protect this feature

| Test file | What it proves |
| --- | --- |
| `test/core/database/database_migrations_test.dart` | Version 1 schema includes `kind`/`category_id` constraints and indexes, `expense_categories` with seeded `Others` id 1 and no `is_default`, partial unique name index, Others gets id ≥ 2 for new rows. |
| `test/features/expense_categories/domain/usecases/expense_category_usecases_test.dart` | Use cases trim names, reject blank/too-long names, pass clock/id to repository, and pass failures through. |
| `test/features/expense_categories/data/datasources/expense_category_local_data_source_test.dart` | Active list order/filtering; insert/rename/delete write row + outbox in one transaction; duplicate active names, missing/inactive, Others protection; reuse of soft-deleted names; in-use blocking including soft-deleted entries; transaction rollback when outbox fails. |
| `test/features/expense_categories/data/repositories/expense_category_repository_impl_test.dart` | Repository maps success and `CategoryInUseException`/other exceptions to `Right`/`Left`. |
| `test/features/expense_categories/presentation/bloc/expense_categories_bloc_test.dart` | `blocTest` coverage for start/retry, add/rename/delete success and failures, in-use failure with count, action reset, and ignoring concurrent actions. |
| `test/features/expense_categories/presentation/views/expense_categories_view_test.dart` | List rendering (Others locked), loading/empty/error/retry, add/rename dialogs, delete confirmation including in-use message, busy/disabled states, and cancel. |
| `test/core/widgets/category_name_dialog_test.dart` | Dialog renders title/initial name/busy/error, submits raw text, and disables actions while busy. |
| `test/features/entries/presentation/bloc/entry_form_bloc_test.dart` | Category load/failure/retry, kind-change selection rules, inline category create success/duplicate/failure, expense category validation. |
| `test/features/entries/presentation/views/entry_form_view_test.dart` | Expense toggle shows category picker with Others selected, validation, New category dialog success and failure, and prefill when editing an expense. |
| `test/features/entries/data/datasources/entry_local_data_source_test.dart` | Expense insert/update checks an active category and joins category names in list queries. |
| `test/core/utils/failure_messages_test.dart` | `CategoryInUseFailure` maps to the count-aware message; `EntryNotFoundFailure` maps to its message. |
| `test/features/settings/presentation/views/settings_view_test.dart` | Expenses section tile is shown and navigates to `/settings/expense-categories`. |
| `test/features/entries/presentation/views/all_entries_view_test.dart` | Rows show signed amounts and dates; filters and edit/delete result handling work. |
| `test/features/dashboard/presentation/views/dashboard_view_test.dart` | Recent expense rows show signed amounts and category names. |

Run everything with `fvm flutter test`.

---

## 10. How to extend it later

- **Category reordering / colors / icons:** add columns through a new migration, extend
  `ExpenseCategory`/model/data source, then surface in the management screen.
- **Deleting unused soft-deleted categories permanently:** add a cleanup path later; the current
  soft delete keeps ids stable for any future sync.
- **Income categories:** currently only expenses have categories; adding them means extending the
  schema CHECK (new migration), `EntryKind` handling, CSV, and the entry form.
- **Undo delete for categories/entries:** add a restore use case that clears `deleted_at` and
  appends an outbox `upsert`; the row and id already exist.
- **Per-category totals/filters:** query entries by `category_id` and aggregate in the dashboard
  domain layer; the join already provides category names.
