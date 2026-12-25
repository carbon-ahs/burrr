# Feature walkthrough: adding an entry from the FAB

This document explains, in plain language, how the first real feature of Burrr works: tapping
the floating **+** button on the dashboard and saving a new income entry. Read this to understand
where each piece of code lives and how the parts talk to each other.

> Status: implemented. This feature covers **creating** an entry only. Editing, deleting,
> viewing entries on the dashboard, and CSV transfer are separate future slices.

---

## 1. What the user sees

1. The dashboard opens with a line chart of the last 7 days' income and the 3 most recent
   payments. The **+** button sits in the bottom right corner.
2. Tapping **+** slides up a bottom sheet titled "New entry".
3. The sheet shows:
   - the current amount in large type, starting at `৳0`;
   - a row of quick-add chips: `+1000`, `+500`, `+200`, `+100`, `+50`;
   - a time chip (defaults to now) and a payment mode dropdown (defaults to Cash);
   - an optional note field;
   - a custom numeric keypad (`1–9`, `00`, `0`, backspace);
   - a **Save entry** button.
4. The user enters the amount with the keypad, taps chips to add preset amounts, and optionally
   changes the time, payment mode, or note.
5. Tapping **Save entry** stores the entry in the local SQLite database. While saving, the
   form locks and the button shows a spinner.
6. On success the sheet closes, the dashboard refreshes its chart and recent payments, and
   shows an "Entry saved" confirmation.

---

## 2. The pieces and where they live

The feature follows the architecture in `docs/architecture.md`: presentation → domain ← data.

| File | Role |
| --- | --- |
| `lib/features/dashboard/presentation/pages/dashboard_page.dart` | Creates `DashboardBloc`, provides it, and requests the first dashboard load. |
| `lib/features/dashboard/presentation/views/dashboard_view.dart` | Hosts the FAB, opens the entry sheet, reloads the dashboard, and shows the "Entry saved" confirmation. |
| `lib/features/entries/presentation/pages/entry_form_sheet.dart` | Creates the `EntryFormBloc`, provides it, and exposes `showEntryFormSheet()`. |
| `lib/features/entries/presentation/views/entry_form_view.dart` | Draws the form and sends user actions to the bloc. Contains no business logic. |
| `lib/features/entries/presentation/widgets/entry_keypad.dart` | The 12-button numeric keypad. |
| `lib/features/entries/presentation/widgets/quick_amount_chips.dart` | The `+1000 … +50` chips. |
| `lib/features/entries/presentation/bloc/entry_form_bloc.dart` | All form logic: digits, chips, caps, validation, submitting, success/failure. |
| `lib/features/entries/presentation/bloc/entry_form_event.dart` | The actions the form accepts (sealed classes). |
| `lib/features/entries/presentation/bloc/entry_form_state.dart` | One state class with status enum, fields, and `copyWith`. |
| `lib/features/entries/domain/entities/income_entry.dart` | The domain object for one entry. |
| `lib/features/entries/domain/entities/payment_mode.dart` | `cash`, `card`, `mobileBanking`. |
| `lib/features/entries/domain/repositories/entry_repository.dart` | Contract for saving entries. |
| `lib/features/entries/domain/usecases/add_entry.dart` | Validates input, builds the entry (UUID + timestamps), asks the repository to save it. |
| `lib/features/entries/data/models/entry_model.dart` | Converts between `IncomeEntry` and the `entries` table row. |
| `lib/features/entries/data/datasources/entry_local_data_source.dart` | Runs the SQLite transaction: insert entry + insert outbox row. |
| `lib/features/entries/data/repositories/entry_repository_impl.dart` | Connects the use case to the data source and converts exceptions to failures. |
| `lib/core/di/injection.dart` | Registers the database, data source, repository, and `AddEntry` in `get_it`. |
| `lib/core/constants/app_strings.dart` | Every label and message shown in the UI. |
| `lib/core/constants/input_limits.dart` | Shared limits: maximum amount and maximum note length. |
| `lib/core/utils/money_formatter.dart` | Formats whole Taka as `৳1,000`. |
| `lib/core/utils/date_time_formatter.dart` | Formats the time shown on the chip. |
| `lib/core/utils/failure_messages.dart` | Maps a `Failure` type to an `AppStrings` message. |
| `lib/core/database/database_tables.dart` | Table and column name constants. |
| `lib/core/sync/sync_outbox.dart` | Outbox value constants (`entry`, `upsert`, `delete`). |

---

## 3. Flow 1 — typing an amount (synchronous)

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
- Every amount-producing action is capped at `InputLimits.maxAmount` (999,999,999 Taka), so the
  app can never build an unreasonable or overflowing number.
- Any edit resets the status to `editing` and clears a previous validation or failure message.
- While submitting or after success, edit events are ignored (`_canEdit`).

Other form fields work the same way: time changes emit `EntryFormOccurredAtChanged`, the payment
dropdown emits `EntryFormPaymentModeChanged`, and the note field emits `EntryFormNoteChanged`.
The time picker opens a date picker and then a time picker; the chosen date and time are combined
into one `DateTime`.

---

## 4. Flow 2 — saving the entry (asynchronous)

```text
User taps "Save entry"
  → EntryFormView adds EntryFormSubmitted
  → EntryFormBloc:
       1. if amount <= 0 → show "Enter an amount greater than zero" and stop
       2. emit status: submitting (form locks, spinner appears)
       3. call AddEntry(amount, occurredAt, paymentMode, note)
            → amount > 0 check
            → note trimmed; blank becomes null; length limited to 500
            → creates IncomeEntry with new UUID, createdAt = updatedAt = now
            → calls EntryRepository.add(entry)
                → EntryRepositoryImpl.execute(...)
                    → EntryLocalDataSource.insertEntry(entry)
                        → opens database (creating it or upgrading it with backup)
                        → one SQLite transaction:
                            • INSERT INTO entries (...)
                            • INSERT INTO sync_outbox (entry, id, upsert, now)
                    → exceptions become Failure via BaseRepository
       4. result is Right  → emit status: success → the view pops the sheet with `true`
          result is Left   → report the error to the bloc and emit status: failure
                             → view shows the mapped failure message under the amount
```

Key points:

- **The database is untouched until Save.** Nothing is written while the user is still editing.
- **All-or-nothing write.** The entry row and its outbox row are written in the same transaction.
  If the entry insert fails (for example, duplicate id), the outbox row is rolled back too.
- **The outbox is for future sync.** The MVP never reads `sync_outbox`. It is written now so a
  future sync feature can replay local changes without redesigning the tables.
- **Errors are values, not exceptions, at the domain boundary.** The data source throws
  `DatabaseException`; `BaseRepository` converts it to `DatabaseFailure` inside `Left(...)`.
  The bloc stores the failure in state; the view maps its type to a message from `AppStrings`.
- **Success closes the sheet and refreshes the dashboard.** The view listens for
  `EntryFormStatus.success` and calls `Navigator.pop(true)`. The dashboard sees `true`, adds
  `DashboardDataRequested` to reload its chart and recent payments, and shows the "Entry saved"
  snackbar.

---

## 5. What exactly gets stored

The `entries` table row for an entry has:

| Column | Example | Meaning |
| --- | --- | --- |
| `id` | `3f2a…` | UUID v4 generated on the device |
| `amount` | `1500` | Whole Bangladeshi Taka |
| `occurred_at` | `1766651400000` | When the money was received, in milliseconds since epoch |
| `note` | `consultation` | Trimmed note, or `NULL` if blank |
| `payment_mode` | `cash` | `cash`, `card`, or `mobileBanking` |
| `created_at` | `1766651400000` | When the entry was created |
| `updated_at` | `1766651400000` | Last change time (same as created for a new entry) |
| `deleted_at` | `NULL` | Soft delete marker, unused until a delete is implemented |

The outbox row has `entity_type = entry`, `entity_id = <the entry id>`,
`operation = upsert`, `created_at = updated_at`, `attempt_count = 0`, `last_error = NULL`.

---

## 6. Edge cases already handled

| Situation | Behavior |
| --- | --- |
| Tapping Save with amount `0` | Shows the amount error; repository is never called. |
| Note longer than 500 characters | Use case returns a `ValidationFailure`; the view shows the validation message. The note field also stops input at 500 characters. |
| Database fails while saving | Bloc reports the error to itself and emits a failure state with the `Failure`; the view shows the mapped message. The user can edit or press Save again. |
| User taps a digit while saving | Ignored (form is locked). |
| Duplicate entry id | The transaction rolls back; the outbox gets no extra row; the failure message is shown. |
| Amount grows too large (many digits or repeated chips) | Capped at 999,999,999 Taka. |

---

## 7. Tests that protect this feature

| Test file | What it proves |
| --- | --- |
| `test/features/entries/domain/usecases/add_entry_test.dart` | UUID/clock injection, note trimming, validation rules, failure pass-through. |
| `test/features/entries/data/models/entry_model_test.dart` | Entity ↔ database row mapping, soft-delete column, unknown payment mode fallback. |
| `test/features/entries/data/datasources/entry_local_data_source_test.dart` | Entry + outbox written together; rollback when the insert fails. |
| `test/features/entries/data/repositories/entry_repository_impl_test.dart` | Success and failure mapping through `BaseRepository`. |
| `test/features/entries/presentation/bloc/entry_form_bloc_test.dart` | Every event handler: digits, cap, `00`, backspace, clear, chips, time, mode, note, zero-amount error, success, failure, clearing errors. |
| `test/features/entries/presentation/views/entry_form_view_test.dart` | Amount/chips/buttons render; taps reach the bloc; error/failure messages appear; saving locks the form. |

Run everything with `fvm flutter test`. The earlier core tests cover the database, migrations,
backup/restore, and base repository.

---

## 8. How to extend it later

- **Edit an existing entry:** reuse `EntryFormBloc` with an initial entry (or add an edit use
  case that updates the row and appends an outbox `upsert`); open the same sheet prefilled.
- **Delete an entry:** soft-delete the row (`deleted_at`, `updated_at`) and append an outbox
  `delete` row in one transaction.
- **New entry field:** add the column in a new `Migration`, extend `IncomeEntry`, `EntryModel`,
  the form state/events/bloc, the view, and later bump the CSV format with an upgrade step.
- **Dashboard reads:** implemented as `getInRange`, `getRecent`, and `getAll` on the repository,
  used by `GetLastSevenDaysIncome`, `GetRecentEntries`, and `GetAllEntries`; see
  `docs/features/dashboard.md`.
