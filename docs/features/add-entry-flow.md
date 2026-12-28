# Feature walkthrough: adding, editing, and deleting an entry

This document explains, in plain language, how the entry form works: tapping the floating **+**
button on the dashboard, saving a new income or expense entry, and tapping an existing entry to
edit or delete it. Read this to understand where each piece of code lives and how the parts talk to
each other.

> Status: implemented. Expense categories and the category management screen are described in
> `docs/features/expenses.md`. Dashboard summaries and lists are described in
> `docs/features/dashboard.md`. CSV transfer is still a future slice.

---

## 1. What the user sees

### Creating a new entry

1. The dashboard opens with summary cards, a seven-day chart, and recent entries. The **+** button
   sits in the bottom right corner.
2. Tapping **+** slides up a bottom sheet titled "New entry". A new entry uses the saved default
   entry type from Settings → **Entry form**; a first-time user starts with **Expense** selected.
   - When the default is **Expense**, the sheet opens at its natural height with **Expense**
     selected, the **Others** category preselected, and no quick-amount chips.
   - When the default is **Income**, the sheet opens at half height showing the top of the form.
     Dragging the sheet up snaps it to full height and reveals the custom keypad. Editing an
     existing entry always uses the regular full-height sheet and ignores this setting.
3. The compact form shows:
   - an **Income / Expense** segmented button (defaults to the saved default type);
   - the current amount in large type, starting at `৳0`, with a **Clear** action once positive;
   - a row of quick-add chips (`+1000`, `+500`, `+200`, `+100`, `+50`) only while **Income** is
     selected; selecting **Expense** hides them;
   - when **Expense** is selected, a **Category** dropdown defaulting to **Others** with a
     compact **New category** action beside it;
   - a time chip (defaults to now) and a payment mode dropdown (defaults to Cash);
   - a compact optional note field;
   - a custom numeric keypad (`1–9`, `00`, `0`, backspace);
   - a top-right filled icon button (check mark, tooltip "Save entry") in the title row.
4. The user enters the amount with the keypad, taps chips to add preset amounts (income only), and
   optionally changes the kind, category (for expenses), time, payment mode, or note. Switching to
   **Expense** hides the chips and shows the category row; switching back to **Income** hides the
   category row and shows the chips again.
5. Tapping the top-right save icon stores the entry in the local SQLite database. While saving, the
   form locks and the icon is replaced with a spinner.
6. On success the sheet closes, the dashboard refreshes its summary cards, chart, and recent
   entries, and shows an "Entry saved" confirmation.

### Editing an existing entry

1. Tapping any payment row on the dashboard recent list or the **All entries** page opens the same
   sheet at regular height, titled "Edit entry", prefilled with the entry's amount, kind, category
   (for expenses), date/time, payment mode, and note.
2. The title row shows a delete icon button (trash, tooltip "Delete entry") beside the top-right
   filled update icon button (check mark, tooltip "Update entry"). There are no bottom Save or
   Delete text buttons.
3. Saving changes refreshes the underlying list/dashboard and shows "Entry updated".
4. If the user saves without changing any normalized value, the sheet still closes and reports
   "Entry updated", but no database write or outbox row is made and `updated_at` stays unchanged.

### Deleting an existing entry

1. In edit mode, tapping the top-right delete icon opens a confirmation dialog: "Delete entry?"
   with **Cancel** and a red **Delete** button.
2. Cancelling leaves the entry and sheet untouched.
3. Confirming locks the form, soft-deletes the entry, closes the sheet, refreshes the list, and
   shows "Entry deleted".

---

## 2. The pieces and where they live

The feature follows the architecture in `docs/architecture.md`: presentation → domain ← data.

| File | Role |
| --- | --- |
| `lib/features/dashboard/presentation/views/dashboard_view.dart` | Hosts the FAB, opens the new-entry sheet, opens edit sheets from recent rows, reloads after a result, and shows the saved/updated/deleted snackbar. |
| `lib/features/entries/presentation/views/all_entries_view.dart` | Lists all active entries and opens the edit sheet on row tap; reloads and shows snackbars for non-null results. |
| `lib/features/entries/presentation/pages/entry_form_sheet.dart` | Resolves the saved default entry type for new entries (falling back to Expense on failure), creates `EntryFormBloc`, wraps an income-default new-entry form in the half-height draggable sheet, and exposes `showEntryFormSheet(context, entry:)`. |
| `lib/features/entries/presentation/views/entry_form_view.dart` | Draws the compact form and forwards user actions to the bloc. Shows the top-right save/update and delete icon actions, hides quick chips for expenses, hosts the new-category dialog and delete confirmation, attaches the sheet's optional scroll controller, and pops the sheet with the result on success. Contains no business logic. |
| `lib/features/entries/presentation/widgets/entry_keypad.dart` | The 12-button numeric keypad with compact 48 px button height. |
| `lib/features/entries/presentation/widgets/quick_amount_chips.dart` | The `+1000 … +50` chips in a horizontally scrollable row, rendered only for income entries. |
| `lib/features/entries/presentation/bloc/entry_form_bloc.dart` | All form logic: default kind/amount input, kind/category rules, category loading/creation, edit prefill, submit/update/delete, locking, validation, success/failure. |
| `lib/features/entries/presentation/bloc/entry_form_event.dart` | Sealed actions accepted by the form. |
| `lib/features/entries/presentation/bloc/entry_form_state.dart` | One state class with status enum, result enum, fields, category/dialog state, validation flags, and `copyWith`. |
| `lib/features/entries/domain/entities/money_entry.dart` | Domain object for one income or expense entry (`amount`, `kind`, `categoryId`, `categoryName`, timestamps, soft-delete marker). |
| `lib/features/entries/domain/entities/entry_kind.dart` | `income` / `expense`. |
| `lib/features/entries/domain/entities/payment_mode.dart` | `cash`, `card`, `mobileBanking`. |
| `lib/features/entries/domain/repositories/entry_repository.dart` | Contract: `add`, `update`, `delete`, `getAll`, `getRecent`, `getInRange`. |
| `lib/features/entries/domain/usecases/add_entry.dart` | Validates input, builds a new `MoneyEntry` (UUID + timestamps), and asks the repository to insert it. |
| `lib/features/entries/domain/usecases/update_entry.dart` | Validates input, detects a no-op edit, creates an updated `MoneyEntry` with the injected clock, and calls the repository. |
| `lib/features/entries/domain/usecases/delete_entry.dart` | Calls `EntryRepository.delete` with the id and injected clock. |
| `lib/features/entries/domain/usecases/get_recent_entries.dart` / `get_all_entries.dart` | Read use cases used by the dashboard and All entries page. |
| `lib/features/entries/data/models/entry_model.dart` | Converts between `MoneyEntry` and the `entries` table row (with joined category name). |
| `lib/features/entries/data/datasources/entry_local_data_source.dart` | Runs SQLite transactions: insert/update/delete entry + outbox row; verifies an active category for expenses; queries with category-name join. |
| `lib/features/entries/data/repositories/entry_repository_impl.dart` | Connects the use cases to the data source and converts exceptions to failures. |
| `lib/features/expense_categories/...` | Category use cases, data source, model, repository, and management screen; see `docs/features/expenses.md`. |
| `lib/core/widgets/category_name_dialog.dart` | Shared add/rename category dialog used by the form's **New category** action. |
| `lib/features/settings/domain/entities/default_entry_kind.dart` | Pure Dart enum (`income`, `expense`) for the saved in-app default entry type, kept in the settings feature so entries domain does not import settings. |
| `lib/features/settings/domain/repositories/entry_defaults_repository.dart` | Contract for reading and saving the default entry type. |
| `lib/features/settings/domain/usecases/get_default_entry_kind.dart` / `set_default_entry_kind.dart` | Read and save the default entry type. |
| `lib/features/settings/data/datasources/entry_defaults_local_data_source.dart` | Reads/writes the `settings.default_entry_kind` string in `SharedPreferences` (`'income'` / `'expense'`, default Expense). |
| `lib/features/settings/data/repositories/entry_defaults_repository_impl.dart` | Wraps the data source with `BaseRepository.execute` so errors become `Failure`s. |
| `lib/core/di/injection.dart` | Registers the database, data sources, repositories, use cases, and category dependencies. |
| `lib/core/constants/app_strings.dart` | Every label and message shown in the UI. |
| `lib/core/constants/input_limits.dart` | Shared limits: max amount, max note length, max category name length. |
| `lib/core/utils/money_formatter.dart` | Formats whole Taka as `৳1,000`, `+৳1,000`, `-৳500`, and signed net totals. |
| `lib/core/utils/date_time_formatter.dart` | Formats the time shown on the chip and entry rows. |
| `lib/core/utils/failure_messages.dart` | Maps a `Failure` type to an `AppStrings` message. |
| `lib/core/database/database_tables.dart` | Table and column name constants. |
| `lib/core/sync/sync_outbox.dart` | Outbox value constants (`entry`, `expense_category`, `upsert`, `delete`). |

---

## 3. Flow 1 — typing an amount and building the form (synchronous)

Typing does not touch the database. It only updates form state:

```text
User taps "1"
  → EntryKeypad calls onDigitPressed(1)
  → EntryFormView adds EntryFormDigitPressed(1) to the bloc
  → EntryFormBloc appends the digit: amount = amount * 10 + 1
  → emits a new EntryFormState
  → BlocConsumer rebuilds the view
  → amount text updates to ৳1
```

Specific rules in the bloc:

- **Digits:** `amount = old * 10 + digit`.
- **`00`:** `amount = old * 100`.
- **Backspace:** `amount = old ~/ 10` (so `5` becomes `0`).
- **Clear:** `amount = 0`.
- **Quick chip:** `amount = old + chip`.
- Every amount-producing action is capped at `InputLimits.maxAmount` (999,999,999 Taka).
- Any edit resets the status to `editing` and clears a previous validation or failure message.
- While submitting, deleting, or after success, edit events are ignored (`_canEdit`).

### Default entry kind and sheet height

- `showEntryFormSheet` calls `GetDefaultEntryKind` only when `entry == null`. Edit sheets pass an
  unused Expense default and never read the preference.
- If reading the preference fails, the new-entry sheet falls back to Expense.
- `EntryFormSheet` maps `DefaultEntryKind` to entries `EntryKind` in presentation and passes it as
  `EntryFormBloc(defaultKind: ...)`.
- A new entry whose default kind is **Income** is wrapped in a `DraggableScrollableSheet`
  (`expand: false`, `minChildSize: 0.5`, default `initialChildSize: 0.5`, `snap: true`,
  `snapSizes: [0.5, 1.0]`). `EntryFormView` attaches the sheet's scroll controller to its single
  scroll view, so dragging up snaps the sheet to full height and reveals the keypad.
- A new entry whose default kind is **Expense**, and every edit sheet, renders the form without the
  draggable wrapper at its natural/modal height.

### Kind and category rules

- The form starts with the supplied `defaultKind` (Expense for a first-time user) and an
  `EntryKind.expense` default initializes `categoryId` to **Others** (id 1); an income default
  starts with `categoryId = null`.
- `EntryFormKindChanged(expense)` keeps the current category if it is valid (`Others` or present in
  the loaded category list); otherwise it selects **Others** (id 1) immediately.
- `EntryFormKindChanged(income)` clears `categoryId` and any category validation error.
- The view shows quick-amount chips only for `kind == income`; expense shows the category row
  (dropdown plus **New category**) instead.
- `EntryFormCategoryChanged` is accepted only while editing an expense and only for a valid
  category id.
- On start, the bloc loads categories with `GetExpenseCategories`. The category section shows a
  progress bar while loading when the list is empty; if loading fails it shows "Could not load
  categories" plus a **Retry** button (`EntryFormCategoriesRetryRequested` reloads without
  resetting the form).
- **New category** resets any previous dialog result (`EntryFormCategoryDialogOpened`) and opens
  `CategoryNameDialog`. Submitting adds `EntryFormCategoryCreated(name)`; on success the new
  category is appended to `state.categories`, selected as `categoryId`, and the dialog closes. On
  failure the dialog stays open with the mapped message. See `docs/features/expenses.md`.

Other form fields work the same way: time changes emit `EntryFormOccurredAtChanged`, the payment
dropdown emits `EntryFormPaymentModeChanged`, and the note field emits `EntryFormNoteChanged`.
The time picker opens a date picker and then a time picker; the chosen date and time are combined
into one `DateTime`.

---

## 4. Flow 2 — saving a new entry (asynchronous)

```text
User taps the top-right save icon ("Save entry" tooltip)
  → EntryFormView adds EntryFormSubmitted
  → EntryFormBloc:
       1. if amount <= 0 → show "Enter an amount greater than zero" and stop
       2. if kind == expense and categoryId == null → show "Choose an expense category" and stop
       3. emit status: submitting (form locks, spinner appears)
       4. call AddEntry(amount, occurredAt, paymentMode, kind, categoryId, note)
            → amount > 0 check
            → note trimmed; blank becomes null; length limited to 500
            → income with a category or expense without a category rejected
            → creates MoneyEntry with new UUID, createdAt = updatedAt = now
            → calls EntryRepository.add(entry)
                → EntryRepositoryImpl.execute(...)
                    → EntryLocalDataSource.insertEntry(entry)
                        → opens database (creating it or upgrading it with backup)
                        → one SQLite transaction:
                            • verify expense category exists and is active (expenses only)
                            • INSERT INTO entries (...)
                            • INSERT INTO sync_outbox (entry, id, upsert, now)
                    → exceptions become Failure via BaseRepository
       5. result is Right  → emit status: success, result: EntryFormResult.saved
                             → the view pops the sheet with EntryFormResult.saved
          result is Left   → addError + emit status: failure
                             → view shows the mapped failure message above the keypad
```

Key points:

- **The database is untouched until Save.** Nothing is written while the user is still editing.
- **All-or-nothing write.** The entry row and its outbox row are written in the same transaction.
  If the entry insert or category check fails, the outbox row is rolled back too.
- **The outbox is for future sync.** The MVP never reads `sync_outbox`. It is written now so a
  future sync feature can replay local changes without redesigning the tables.
- **Errors are values, not exceptions, at the domain boundary.** The data source throws
  `DatabaseException`/`ValidationException`; `BaseRepository` converts them to `Failure`s inside
  `Left(...)`. The bloc stores the failure in state; the view maps its type to a message from
  `AppStrings`.
- **Success closes the sheet with a result.** `EntryFormView` listens for the transition to
  `EntryFormStatus.success` and calls `Navigator.pop(state.result)`. The dashboard sees
  `EntryFormResult.saved`, adds `DashboardDataRequested` to reload, and shows "Entry saved".

---

## 5. Flow 3 — editing an existing entry

```text
User taps an entry row (Dashboard recent list or All entries)
  → showEntryFormSheet(context, entry: entry)
      → does not read the default entry kind; passes EntryKind.expense as unused default
      → EntryFormSheet creates EntryFormBloc and adds EntryFormStarted(entry: entry)
      → bloc emits state prefilled with the entry's values
      → loads active categories for the expense picker
  → EntryFormView shows "Edit entry" with top-right update (check) and delete (trash) icons
  → user changes one or more fields and taps the top-right update icon
      → EntryFormSubmitted
      → UpdateEntry(original: editingEntry, amount, occurredAt, kind, categoryId,
                    paymentMode, note):
            1. validates amount > 0 and note length <= 500
            2. validates kind/category rules
            3. compares normalized values:
                 - amount
                 - occurredAt by epoch milliseconds
                 - kind
                 - categoryId (null for income)
                 - paymentMode
                 - note (trimmed; blank and null are equivalent)
               if nothing changed → returns Right(original) without calling the repository
            4. otherwise builds a new entry with the same id/createdAt/deletedAt,
               updatedAt = injected clock now, and calls EntryRepository.update(updated)
                 → SQLite transaction:
                     • verify active expense category (expenses only)
                     • UPDATE active row fields + updated_at WHERE id = ? AND deleted_at IS NULL
                     • if 0 rows updated → EntryNotFoundException → EntryNotFoundFailure
                     • INSERT sync_outbox (entry, id, upsert, now)
      → Right → status success, result: EntryFormResult.updated
      → Left  → addError + status failure, mapped message shown in the sheet
  → sheet closes with updated on success
  → caller (dashboard or All entries) adds its reload event
  → shows "Entry updated" snackbar
```

A no-op save still closes the sheet with `EntryFormResult.updated`; the caller reloads and shows
the confirmation, while the database row, its `updated_at`, and `sync_outbox` are unchanged.

If the entry was already deleted or is missing, the repository returns
`EntryNotFoundFailure`; the sheet shows "This entry no longer exists." and stays open.

---

## 6. Flow 4 — deleting an existing entry

```text
In edit mode, user taps the top-right delete (trash) icon
  → EntryFormView shows AlertDialog "Delete entry?" (Cancel / Delete)
  → Cancel pops the dialog; nothing is sent
  → Delete pops the dialog and adds EntryFormDeleteRequested
      → EntryFormBloc emits status: deleting (form locked)
      → DeleteEntry(id: original.id): calls EntryRepository.delete with injected clock now
          → EntryLocalDataSource.deleteEntry transaction:
              • UPDATE entries SET deleted_at = now, updated_at = now
                WHERE id = ? AND deleted_at IS NULL
              • if 0 rows updated → EntryNotFoundException → EntryNotFoundFailure
              • INSERT sync_outbox (entry, id, delete, now)
      → Right → status success, result: EntryFormResult.deleted
      → Left  → addError + status failure, mapped message shown in the sheet
  → sheet closes with deleted on success
  → caller reloads its list; entry disappears
  → shows "Entry deleted" snackbar
```

Delete is always a soft delete: the row stays in SQLite with `deleted_at` set and keeps its
`category_id`, so a category referenced only by deleted entries is still considered in use.

---

## 7. What exactly gets stored

The `entries` table row for an entry has:

| Column | Example | Meaning |
| --- | --- | --- |
| `id` | `3f2a…` | UUID v4 generated on the device |
| `amount` | `1500` | Positive whole Bangladeshi Taka; kind decides sign |
| `occurred_at` | `1766651400000` | When the money moved, in milliseconds since epoch |
| `note` | `consultation` | Trimmed note, or `NULL` if blank |
| `payment_mode` | `cash` | `cash`, `card`, or `mobileBanking` |
| `kind` | `expense` | `income` or `expense` |
| `category_id` | `2` | Expense category id, or `NULL` for income |
| `created_at` | `1766651400000` | When the entry was first created |
| `updated_at` | `1766651400000` | Last change time (same as created for a new entry) |
| `deleted_at` | `NULL` | Soft delete marker; set to delete time on delete |

Outbox rows:

- Create: `entity_type = entry`, `entity_id = <entry id>`, `operation = upsert`,
  `created_at = updated_at`, `attempt_count = 0`, `last_error = NULL`.
- Update (only when a field changed): same with `operation = upsert` and `created_at = updated_at`.
- Delete: same with `operation = delete` and `created_at = deleted_at`.

List queries LEFT JOIN `expense_categories` on `entries.category_id = expense_categories.id` to
return `categoryName` for display; category names are never stored on the entry row.

---

## 8. Edge cases already handled

| Situation | Behavior |
| --- | --- |
| Tapping Save with amount `0` | Shows the amount error; repository is never called. |
| Saving an expense with no category | Shows the category error; repository is never called. |
| Note longer than 500 characters | Use case returns a `ValidationFailure`; the view shows the validation message. The note field also stops input at 500 characters. |
| Database fails while saving/updating/deleting | Bloc reports the error to itself and emits a failure state with the `Failure`; the view shows the mapped message. The user can edit or retry. |
| User taps a control while saving/deleting | Ignored (form is locked; buttons/chips/dropdowns disabled). |
| Duplicate entry id | The transaction rolls back; the outbox gets no extra row; the failure message is shown. |
| Amount grows too large (many digits or repeated chips) | Capped at 999,999,999 Taka. |
| Saving an edit with no changes | No database write, no outbox row, original `updated_at` kept; sheet closes as updated. |
| Editing an entry changing only whitespace in the note | Treated as unchanged (notes are normalized/trimmed). |
| Editing an entry whose category no longer exists/is inactive | Expense category verification rejects the write with a validation failure. |
| Editing/deleting an entry that is already soft-deleted or missing | `EntryNotFoundFailure` shown as "This entry no longer exists." |
| Cancelling delete confirmation | Dialog closes; entry is untouched. |
| Dismissing the sheet by dragging/scrolling or back | Sheet pops with `null`; caller does not reload or show a snackbar. |
| Saved default entry kind is Expense | New-entry sheet opens at regular height with Expense selected, Others preselected, and no quick-amount chips. |
| Saved default entry kind is Income | New-entry sheet opens at half height; dragging up snaps to full height and reveals the keypad. |
| Reading the default entry kind fails | New entry falls back to Expense and still opens. |
| Editing any entry | Saved default entry kind is ignored; sheet is regular height and prefilled from the entry. |
| Switching kind in the form | Quick chips appear only for Income; selecting Expense hides them and shows the category row with Others selected if none was valid. |

---

## 9. Tests that protect this feature

| Test file | What it proves |
| --- | --- |
| `test/features/entries/domain/usecases/add_entry_test.dart` | UUID/clock injection, note trimming, income/expense category validation, failure pass-through. |
| `test/features/entries/domain/usecases/update_entry_test.dart` | Validation, no-op detection (including millisecond equality and blank/null notes), updated timestamp from clock, preserved id/createdAt, failure pass-through. |
| `test/features/entries/domain/usecases/delete_entry_test.dart` | Soft-delete time from injected clock, id forwarding, failure pass-through. |
| `test/features/entries/data/models/entry_model_test.dart` | Entity ↔ database row mapping including kind/category/joined category name, soft-delete column, unknown payment mode fallback. |
| `test/features/entries/data/datasources/entry_local_data_source_test.dart` | Entry + outbox written together; expense category checks; update/delete behavior; rollback when the outbox insert fails; soft-delete filtering and category join. |
| `test/features/entries/data/repositories/entry_repository_impl_test.dart` | Success and failure mapping through `BaseRepository` for add/update/delete/list. |
| `test/features/entries/presentation/bloc/entry_form_bloc_test.dart` | Every event handler: default income/expense start, digits, cap, `00`, backspace, clear, chips, kind/category rules, category load/retry/dialog/create, time/mode/note, validation, add/edit/no-op/failure, delete, locking/ignored events. |
| `test/features/entries/presentation/pages/entry_form_sheet_test.dart` | New entries open at half height when the saved default is Income (draggable sheet snaps 0.5 → 1.0), open without the draggable wrapper for Expense, fall back to Expense when the preference read fails, and edit mode never reads the preference or uses the half-height sheet. |
| `test/features/entries/presentation/views/entry_form_view_test.dart` | Form rendering, top-right save/update/delete icon tooltips, chips hidden for expenses, taps to bloc, expense toggle/category picker, new-category dialog success/failure, edit prefill, update/delete confirmation, failure messages, busy/disabled states. |
| `test/features/entries/presentation/views/all_entries_view_test.dart` | Mixed signed rows with categories; loading/empty/failure/retry; opening edit sheet; reload + snackbar after update/delete; dismiss does nothing. |
| `test/features/dashboard/presentation/views/dashboard_view_test.dart` | Tapping a recent row opens the prefilled edit sheet; saving/deleting reloads and shows the confirmation. |
| `test/features/settings/presentation/views/settings_view_test.dart` | Settings renders the default entry type control (Expense first, then saved Income), selecting Income/Expense calls the cubit, and the dark-mode/category tests still pass. |
| `test/features/settings/...` | Default entry kind data source, repository, use cases, and `DefaultEntryKindCubit` coverage; see `docs/features/settings.md`. |

Run everything with `fvm flutter test`. The earlier core tests cover the database, migrations,
backup/restore, and base repository.

---

## 10. How to extend it later

- **New entry field:** add the column in a new `Migration`, extend `MoneyEntry`, `EntryModel`,
  the form state/events/bloc, the view, and later bump the CSV format with an upgrade step.
- **Per-day entry list / range selector:** repository already exposes `getInRange`; add a
  dashboard state/event and a new use case to bucket entries by day.
- **Undo delete:** add a restore use case that clears `deleted_at` and appends an outbox `upsert`;
  the soft-deleted row and id remain available.
- **CSV export/import:** implement `data_transfer` using the current schema, adding `kind` and
  category fields to CSV version 1.
