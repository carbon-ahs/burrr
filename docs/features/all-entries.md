# Feature walkthrough: all entries

This document explains, in plain language, the **All entries** screen (`/entries`). It shows
every active income and expense entry and lets the user narrow the list by kind and by date
range.

---

## 1. What the user sees

1. Open the **Entries** tab or tap **See all** on the dashboard.
2. While the first load is running, the centre of the screen shows the Burrr loading logo
   (`RotatingLogo`) spinning clockwise.
3. Once data is loaded, the filter bar at the top shows:
   - kind chips: **All**, **Income**, **Expense** (the selected chip is highlighted);
   - a **Date range** filter chip with a calendar icon;
   - a **Clear filters** button that appears only when at least one filter is active.
4. The list below shows the matching entries, newest first. Each row is the shared
   `EntryPaymentTile` with signed amount, category name (for expenses), note, payment mode,
   and date/time.
5. Tapping **Date range** opens the Material date range picker. Choosing a range and tapping
   **Apply** updates the chip to show the selected dates (for example
   `25 Dec 2026 – 27 Dec 2026`) and filters the list.
6. Tapping **Income** or **Expense** limits the list to that kind. Tapping **All** shows both
   kinds again.
7. If no entries exist at all, the screen shows **No entries yet**. If entries exist but the
   active filters hide every one, it shows **No entries match these filters**.
8. Tapping an entry opens the edit sheet prefilled with that entry. Saving, updating, or
   deleting reloads the list, keeps the active filters, and shows the usual confirmation
   snackbar. Dismissing the sheet does nothing.
9. If the first load fails, the screen shows the mapped error message and a **Retry** button.

---

## 2. The pieces and where they live

| File | Role |
| --- | --- |
| `lib/features/entries/presentation/pages/all_entries_page.dart` | Creates `AllEntriesBloc` with `GetAllEntries` and `FilterEntries` from `get_it`, then dispatches `AllEntriesDataRequested`. |
| `lib/features/entries/presentation/views/all_entries_view.dart` | Shows the `RotatingLogo` loader, error/retry view, filter bar, empty states, and the entry list. Opens the edit sheet and reloads on a non-null result. |
| `lib/features/entries/presentation/widgets/entries_filter_bar.dart` | Kind choice chips, date-range filter chip, date range picker, and the conditional **Clear filters** button. Emits callbacks only; no filtering logic. |
| `lib/features/entries/presentation/bloc/all_entries_bloc.dart` | Loads all active entries, caches them, and re-applies the active `EntryFilter` after every load or filter change. |
| `lib/features/entries/presentation/bloc/all_entries_event.dart` | Sealed events: `AllEntriesDataRequested`, `AllEntriesKindFilterChanged`, `AllEntriesDateRangeFilterChanged`, `AllEntriesFiltersCleared`. |
| `lib/features/entries/presentation/bloc/all_entries_state.dart` | Single state class with `status`, the visible filtered `entries`, the active `filter`, and optional `failure`. |
| `lib/features/entries/domain/entities/entry_filter.dart` | Value object for the filter: nullable `kind`, inclusive `startDate` / `endDate`, `isActive`, `hasDateRange`, and immutable `withKind` / `withDateRange` helpers. |
| `lib/features/entries/domain/usecases/filter_entries.dart` | Pure use case that filters entries by kind and inclusive local calendar dates while preserving order. |
| `lib/features/entries/domain/usecases/get_all_entries.dart` | Loads every active entry through `EntryRepository.getAll()`. |
| `lib/core/di/injection.dart` | Registers `FilterEntries` as a lazy singleton. |
| `lib/core/utils/date_time_formatter.dart` | `dateRange(start, end)` formats the range chip label. |
| `lib/core/constants/app_strings.dart` | Filter labels, **Apply**, **Clear filters**, and the no-matches message. |

---

## 3. Flow — loading and filtering

```text
AllEntriesPage creates AllEntriesBloc and adds AllEntriesDataRequested
  → AllEntriesBloc emits status loading
  → GetAllEntries() → EntryRepository.getAll() → EntryLocalDataSource.getAllEntries()
  → AllEntriesBloc caches the full list and emits status success with
       entries = FilterEntries(entries: all, filter: currentFilter)
  → AllEntriesView renders the filter bar and list (or the spinning RotatingLogo while loading)

User taps Income
  → EntriesFilterBar calls onKindChanged(EntryKind.income)
  → AllEntriesView adds AllEntriesKindFilterChanged(EntryKind.income)
  → AllEntriesBloc updates state.filter via EntryFilter.withKind
  → FilterEntries re-filters the cached list (no database read)
  → AllEntriesView rebuilds with only income rows

User picks a date range in the picker and taps Apply
  → EntriesFilterBar calls onDateRangeChanged(start, end)
  → AllEntriesView adds AllEntriesDateRangeFilterChanged(startDate, endDate)
  → AllEntriesBloc updates state.filter via EntryFilter.withDateRange
  → FilterEntries keeps entries with occurredAt in [start 00:00, end+1 day 00:00)
  → AllEntriesView rebuilds

User taps Clear filters
  → AllEntriesView adds AllEntriesFiltersCleared
  → AllEntriesBloc resets the filter to const EntryFilter()
  → FilterEntries returns the full cached list again
```

Filtering is instant because the bloc keeps the loaded entries in memory. Reloading the
database (for example after an edit) re-applies the current filter to the fresh rows, so the
user's selection survives a refresh. Failure to load is still surfaced through
`addError(failure)` and `AllEntriesState.failure`.

---

## 4. Edge cases handled

| Situation | Behavior |
| --- | --- |
| No entries and no filter | Shows **No entries yet**. |
| Entries exist but filter matches none | Shows **No entries match these filters**; filter bar stays visible so filters can be changed or cleared. |
| Date range starts on a day with entries | Entries at any time on the start day are included (inclusive start). |
| Date range ends on a day with entries | Entries at any time on the end day are included (inclusive through 23:59:59.999 local time). |
| Entry at local midnight the day after the end date | Excluded (exclusive next-day boundary). |
| User cancels the date picker | No event is sent; existing filter stays as it was. |
| Selected kind chip is tapped again | No-op; **All** must be tapped to remove the kind filter. |
| Filter change before a reload finishes | The filter is stored in state and applied to the entries when the load completes. |
| First load fails | Full-screen mapped error message with **Retry**. |
| Edit/update/delete from a row | Reloads entries, keeps filters, shows the confirmation snackbar. |
| Dismissing edit sheet | No reload and no snackbar. |

---

## 5. Tests

| Test file | What it proves |
| --- | --- |
| `test/features/entries/domain/usecases/filter_entries_test.dart` | Empty filter keeps order; kind filters; inclusive local-day range boundaries; open bounds; combined filters; reversed range yields empty. |
| `test/features/entries/presentation/bloc/all_entries_bloc_test.dart` | Loading → success/failure; kind filter changes; date range filter; clear filters; active filter survives reload. |
| `test/features/entries/presentation/views/all_entries_view_test.dart` | Rotating logo loader; filter controls render and reflect selection; kind chip and clear button dispatch events; no-matches empty state; date range chip opens picker; plus existing edit/delete/reload coverage. |
| `test/core/utils/date_time_formatter_test.dart` | Date range label formatting with year. |
