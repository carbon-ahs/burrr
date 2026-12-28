# Feature walkthrough: all entries

This document explains, in plain language, the **All entries** screen (`/entries`). It shows
every active income and expense entry and lets the user narrow the list by amount search, kind,
and date range.

---

## 1. What the user sees

1. Open the **Entries** tab or tap **See all** on the dashboard.
2. While the first load is running, the centre of the screen shows the Burrr loading logo
   (`RotatingLogo`) spinning clockwise.
3. Once data is loaded, the bar at the top shows:
   - a search field with the placeholder **Search amount**, a magnifying-glass **Search entries**
     icon button, and a **Filter entries** icon button;
   - the filter chips are hidden until **Filter entries** is tapped. Tapping it shows or hides
     the panel; when first opened, **All** is selected. The panel contains kind chips **All**,
     **Income**, **Expense** (the selected chip is highlighted), a **Date range** filter chip
     with a calendar icon, and a **Clear filters** button that appears only when at least one
     filter is active.
4. The list below shows the matching entries, newest first. Each row is the shared
   `EntryPaymentTile` with the signed amount and date/time.
5. Typing amount digits and tapping the magnifying-glass button (or the keyboard search action)
   filters entries whose whole-Taka amount contains those digits. Submitting an empty search
   clears the amount search.
6. Tapping **Date range** opens the Material date range picker. Choosing a range and tapping
   **Apply** updates the chip to show the selected dates (for example
   `25 Dec 2026 – 27 Dec 2026`) and filters the list.
7. Tapping **Income** or **Expense** limits the list to that kind. Tapping **All** shows both
   kinds again.
8. Search, kind, and date range filters combine (all active constraints must match).
9. If no entries exist at all, the screen shows **No entries yet**. If entries exist but the
   active search or filters hide every one, it shows **No entries match these filters**.
10. Tapping an entry opens the edit sheet prefilled with that entry. Saving, updating, or
    deleting writes through the shared entry repository, which announces the change on a
    broadcast stream. Both this list and the dashboard reload automatically; the active filters
    and search stay selected, and the usual confirmation snackbar appears. Dismissing the sheet
    does not write anything or show a snackbar.
11. If the first load fails, the screen shows the mapped error message and a **Retry** button.

---

## 2. The pieces and where they live

| File | Role |
| --- | --- |
| `lib/features/entries/presentation/pages/all_entries_page.dart` | Creates `AllEntriesBloc` with `GetAllEntries`, `FilterEntries`, and `WatchEntryChanges` from `get_it`, then dispatches `AllEntriesDataRequested` for the first load. |
| `lib/features/entries/presentation/views/all_entries_view.dart` | Shows the `RotatingLogo` loader, error/retry view, search/filter bar, empty states, and the entry list. Opens the edit sheet and shows the confirmation snackbar on a non-null result; it does not dispatch its own reload. |
| `lib/features/entries/presentation/widgets/entries_filter_bar.dart` | Amount search field (digits only), **Search entries** and **Filter entries** icon buttons, collapsible kind choice chips, date-range filter chip, date range picker, and the conditional **Clear filters** button. Emits callbacks only; no filtering logic. |
| `lib/features/entries/presentation/bloc/all_entries_bloc.dart` | Loads all active entries, caches them, and re-applies the active `EntryFilter` after every load or filter change. Subscribes to `WatchEntryChanges` and dispatches `AllEntriesDataRequested` when the repository reports a change; cancels the subscription in `close()`. |
| `lib/features/entries/presentation/bloc/all_entries_event.dart` | Sealed events: `AllEntriesDataRequested`, `AllEntriesKindFilterChanged`, `AllEntriesDateRangeFilterChanged`, `AllEntriesSearchQueryChanged`, `AllEntriesFiltersCleared`. |
| `lib/features/entries/presentation/bloc/all_entries_state.dart` | Single state class with `status`, the visible filtered `entries`, the active `filter`, and optional `failure`. |
| `lib/features/entries/domain/entities/entry_filter.dart` | Value object for the filter: nullable `kind`, inclusive `startDate` / `endDate`, `searchQuery`, `isActive`, `hasDateRange`, and immutable `withKind` / `withDateRange` / `withSearchQuery` helpers. |
| `lib/features/entries/domain/usecases/filter_entries.dart` | Pure use case that filters entries by kind, inclusive local calendar dates, and amount digit text while preserving order. |
| `lib/features/entries/domain/usecases/get_all_entries.dart` | Loads every active entry through `EntryRepository.getAll()`. |
| `lib/features/entries/domain/usecases/watch_entry_changes.dart` | Exposes `EntryRepository.watchChanges()` as a use case so the bloc can subscribe to entry change notifications. |
| `lib/features/entries/data/repositories/entry_repository_impl.dart` | Owns the broadcast change stream; emits one notification after each successful add, update, or delete. |
| `lib/features/entries/domain/repositories/entry_repository.dart` | Repository contract including `watchChanges()`. |
| `lib/core/di/injection.dart` | Registers `FilterEntries` and `WatchEntryChanges` as lazy singletons; `WatchEntryChanges` shares the singleton `EntryRepository` with the write use cases. |
| `lib/core/utils/date_time_formatter.dart` | `dateRange(start, end)` formats the range chip label. |
| `lib/core/constants/app_strings.dart` | Search placeholder and button tooltips, filter labels, **Apply**, **Clear filters**, and the no-matches message. |

---

## 3. Flow — loading and filtering

```text
AllEntriesPage creates AllEntriesBloc and adds AllEntriesDataRequested
  → AllEntriesBloc emits status loading
  → GetAllEntries() → EntryRepository.getAll() → EntryLocalDataSource.getAllEntries()
  → AllEntriesBloc caches the full list and emits status success with
       entries = FilterEntries(entries: all, filter: currentFilter)
  → AllEntriesView renders the filter bar and list (or the spinning RotatingLogo while loading)

User types `500` and taps the search icon (or keyboard search)
  → EntriesFilterBar calls onSearchSubmitted('500')
  → AllEntriesView adds AllEntriesSearchQueryChanged('500')
  → AllEntriesBloc updates state.filter via EntryFilter.withSearchQuery
  → FilterEntries keeps entries whose amount text contains `500`
  → AllEntriesView rebuilds with the matching rows

User taps the filter icon
  → EntriesFilterBar toggles the chip panel open or closed (local UI state only)
  → first open shows the existing filter with All selected (state.filter.kind == null)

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
  → EntriesFilterBar clears the search field to match the reset filter
  → FilterEntries returns the full cached list again

Entry added, updated, or deleted anywhere in the app (in-process)
  → EntryRepositoryImpl writes to SQLite, then emits on its broadcast change stream
  → WatchEntryChanges forwards the stream to each subscribed page bloc
  → AllEntriesBloc adds AllEntriesDataRequested (same route as the initial load)
  → GetAllEntries() loads fresh rows, then FilterEntries re-applies state.filter
  → AllEntriesView rebuilds with the refreshed, still-filtered list
```

Filtering is instant because the bloc keeps the loaded entries in memory. Reloading the
database re-applies the current filter to the fresh rows, so the user's selection survives a
refresh. Failure to load is still surfaced through `addError(failure)` and
`AllEntriesState.failure`.

The change stream is an invalidation signal carrying no entry data. It lives on the singleton
`EntryRepository` process-wide instance, so `DashboardBloc` and `AllEntriesBloc` both receive
the same notifications without depending on each other. Each bloc cancels only its own
`StreamSubscription` in `close()`; the repository owns the controller. A bloc created after a
change still loads through its initial `AllEntriesDataRequested` because the stream does not
replay past notifications.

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
| Non-digit typed in the search field | Ignored by the digits-only input formatter. |
| Search submitted with empty text | Clears the amount search and restores entries allowed by the other filters. |
| Search and kind/date filters active together | All constraints must match (logical AND). |
| Filter icon tapped while filters are open | Hides the chip panel; active filter and search state are preserved. |
| Clear filters tapped | Resets kind, date range, and search query, and clears the search field. |
| Filter change before a reload finishes | The filter is stored in state and applied to the entries when the load completes. |
| First load fails | Full-screen mapped error message with **Retry**. |
| Edit/update/delete from a row | Reloads entries from the repository change stream, keeps filters, shows the confirmation snackbar. |
| Edit/update/delete from the Dashboard | Reloads this screen through the shared stream even when it is the retained, not-currently-visible tab; filters stay active. |
| Dismissing edit sheet | No write, no notification, no reload, and no snackbar. |
| Repository write fails | No change notification is emitted, so no reload happens. |
| Entry saved from the quick-add home screen widget | The widget runs in a separate background isolate with its own repository instance, so this in-process stream does not reach a running app's blocs; the entry appears after the next load/reopen (see `docs/features/quick-add-widget.md`). |

---

## 5. Tests

| Test file | What it proves |
| --- | --- |
| `test/features/entries/domain/usecases/filter_entries_test.dart` | Empty filter keeps order; kind filters; inclusive local-day range boundaries; open bounds; combined filters; reversed range yields empty; amount digit search, trimming, and combination with kind/date filters. |
| `test/features/entries/domain/usecases/watch_entry_changes_test.dart` | Forwards the repository change stream. |
| `test/features/entries/data/repositories/entry_repository_impl_test.dart` | `watchChanges` supports multiple listeners, emits once per successful add/update/delete after the write finishes, and emits nothing on failure. |
| `test/features/entries/presentation/bloc/all_entries_bloc_test.dart` | Loading → success/failure; kind filter changes; date range filter; amount search filtering, combining with filters, and clearing; clear filters (including search); active filter survives reload; reloading on repository changes keeps the active filter; cancels the change subscription on close. |
| `test/features/entries/presentation/views/all_entries_view_test.dart` | Rotating logo loader; search field, icon buttons, and hidden-by-default filter chips with All preselected; filter toggle; search icon and keyboard submission, digits-only input, prefilled search; kind chip and clear button dispatch events; no-matches empty state; date range chip opens picker; edit/delete show snackbars without manually dispatching a reload; dismiss does nothing. |
| `test/core/utils/date_time_formatter_test.dart` | Date range label formatting with year. |
