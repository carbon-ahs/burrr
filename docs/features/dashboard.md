# Feature walkthrough: dashboard

This document explains, in plain language, what the dashboard shows and how the pieces work
together. The dashboard is the first screen in the app (`/`). It answers, at a glance: over the
last seven days, how much income came in, how much was spent, what is the net, and what were the
latest entries?

---

## 1. What the user sees

1. The app opens on a screen titled **Dashboard** with the Burrr logo in the app bar.
2. Three summary cards show the last seven days:
   - **Income** — total income formatted as `৳x`;
   - **Expenses** — total expenses formatted as `৳x`;
   - **Net** — income minus expenses, formatted as `+৳x`, `-৳x`, or `৳0` when balanced.
3. A card titled **Last 7 days** shows a two-line chart with one point per local calendar day for
   each series, ending today:
   - **Income** line in the primary color and **Expenses** line in the error color, with a legend
     and visible markers;
   - days with no activity sit on the zero line;
   - the horizontal axis shows three-letter weekday names (for example `Mon`);
   - the vertical axis starts at zero and uses compact Taka labels (`৳1K`);
   - tapping a point shows a tooltip with the date, series label, and exact amount (for example
     `25 Dec · Income ৳2,500`).
4. Below the chart is a **Recent entries** heading with a **See all** button on the right.
5. Up to three entry rows appear under the heading, newest first. Each row shows:
   - an icon (receipt for expenses, payment-mode icon for income);
   - the signed amount: `+৳2,500` in the primary color for income, `-৳500` in the error color for
     expenses;
   - for expenses, the category name; the note when one was entered; and the payment-mode name;
   - when the entry occurred, for example `25 Dec, 9:30 AM`.
6. If there are no entries yet, the list shows **No entries yet**.
7. Tapping **See all** switches to the **Entries** tab (`/entries`), which lists every active entry
   (both kinds, with the same row layout). The bottom navigation has three tabs: **Dashboard**,
   **Entries**, and **Settings**.
8. Tapping the **+** floating button opens the new-entry sheet. After saving, the dashboard reloads
   and shows the updated cards, chart, and recent list, along with the `Entry saved` confirmation.
9. Tapping any recent entry row (or any row on the All entries page) opens the same sheet prefilled
   for editing. Updating or deleting closes the sheet, reloads the dashboard/list, updates the
   cards, chart, and rows, and shows `Entry updated` or `Entry deleted`. Dismissing the sheet does
   nothing.

---

## 2. The pieces and where they live

The feature follows the architecture in `docs/architecture.md`: presentation → domain ← data.

| File | Role |
| --- | --- |
| `lib/features/dashboard/presentation/pages/dashboard_page.dart` | Creates `DashboardBloc`, provides it to the view, and requests the first load. |
| `lib/features/dashboard/presentation/views/dashboard_view.dart` | Draws the scaffold, loading/error states, summary cards, chart card, recent entries header/list, and the FAB. Opens the entry sheet and reloads after non-null results. |
| `lib/features/dashboard/presentation/bloc/dashboard_bloc.dart` | Handles `DashboardDataRequested`: loads the weekly summary and the latest 3 entries, then emits success or failure while keeping existing data visible where possible. |
| `lib/features/dashboard/presentation/bloc/dashboard_event.dart` | Sealed event: `DashboardDataRequested`. |
| `lib/features/dashboard/presentation/bloc/dashboard_state.dart` | One state class with `DashboardStatus` (`initial`, `loading`, `success`, `failure`), `WeeklySummary? summary`, recent entries, and optional `Failure`. |
| `lib/features/dashboard/presentation/widgets/weekly_income_chart.dart` | The Syncfusion two-line chart with weekday labels, compact Taka axis, series legend, markers, and formatted tooltips. |
| `lib/features/dashboard/presentation/widgets/recent_payment_tile.dart` | One compact entry card in the dashboard's recent list (signed amount, category, note, payment mode, time), tappable for editing. |
| `lib/features/dashboard/domain/entities/daily_summary.dart` | Domain value: a local date with income and expense totals; exposes `net`. |
| `lib/features/dashboard/domain/entities/weekly_summary.dart` | Domain value: seven `DailySummary` rows plus `totalIncome`, `totalExpense`, and `totalNet`. |
| `lib/features/dashboard/domain/usecases/get_last_seven_days_summary.dart` | Computes the seven-day window from a clock, asks the repository for entries in range, and buckets income/expense per local day, zero-filling empty days and computing period totals. |
| `lib/features/entries/domain/entities/money_entry.dart` | Income/expense entry entity (`kind`, `categoryId`, `categoryName`, amount, time, payment mode, note). |
| `lib/features/entries/domain/usecases/get_recent_entries.dart` | Returns up to `limit` recent active entries (the dashboard asks for 3). |
| `lib/features/entries/domain/usecases/get_all_entries.dart` | Returns every active entry for the **See all** screen. |
| `lib/features/entries/domain/usecases/update_entry.dart` / `delete_entry.dart` | Used by the edit sheet opened from rows. |
| `lib/features/entries/domain/repositories/entry_repository.dart` | Repository contract: `add`, `update`, `delete`, `getAll`, `getRecent`, `getInRange`. |
| `lib/features/entries/data/datasources/entry_local_data_source.dart` | SQLite queries filtering `deleted_at IS NULL`, joining category names, ordering by `occurred_at`, applying ranges and limits. |
| `lib/features/entries/data/repositories/entry_repository_impl.dart` | Wraps the data source with `BaseRepository.execute` so exceptions become `Failure`s. |
| `lib/features/entries/presentation/pages/all_entries_page.dart` | Creates `AllEntriesBloc` for the `/entries` route. |
| `lib/features/entries/presentation/views/all_entries_view.dart` | Loading (`RotatingLogo`), error/retry, empty, filtered-empty, and list states for all entries; opens the edit sheet on tap, reloads and shows snackbars for non-null results. See `docs/features/all-entries.md`. |
| `lib/features/entries/presentation/widgets/entries_filter_bar.dart` | Kind chips and date-range filter controls above the all-entries list. |
| `lib/features/entries/domain/entities/entry_filter.dart` | Filter value object (kind, inclusive start/end dates). |
| `lib/features/entries/domain/usecases/filter_entries.dart` | Pure kind + local-date filter applied to the loaded entries. |
| `lib/features/entries/presentation/bloc/all_entries_bloc.dart` | Handles data requests and filter changes (`AllEntriesKindFilterChanged`, `AllEntriesDateRangeFilterChanged`, `AllEntriesFiltersCleared`), reapplying the filter after reloads. |
| `lib/features/entries/presentation/widgets/entry_payment_tile.dart` | Entry card used by the all-entries list. |
| `lib/features/entries/presentation/pages/entry_form_sheet.dart` | Opens the add/edit sheet and returns `EntryFormResult?` (`saved`, `updated`, `deleted`, or `null`). |
| `lib/app/router/app_routes.dart` / `app_router.dart` | Route path constants and branch routes: `/`, `/entries`, `/settings`. |
| `lib/core/di/injection.dart` | Registers `GetRecentEntries`, `GetAllEntries`, and `GetLastSevenDaysSummary`. |
| `lib/core/constants/app_strings.dart` | Every label and message shown on these screens. |
| `lib/core/utils/money_formatter.dart` | Taka formatting: `format`, `formatIncome` (`+৳`), `formatExpense` (`-৳`), `formatNet`, compact axis labels. |
| `lib/core/utils/date_time_formatter.dart` | Weekday labels, short dates for tooltips, and date-time labels for rows. |
| `lib/core/constants/app_dimensions.dart` | Spacing and chart dimensions/constants. |

---

## 3. Flow 1 — opening the dashboard

```text
App opens "/" → DashboardPage
  → creates DashboardBloc from getIt use cases
  → adds DashboardDataRequested
  → GoRouter builds DashboardView
      → DashboardBloc emits loading
      → GetLastSevenDaysSummary:
            clock → today (local midnight)
            start = today - 6 days, end = tomorrow
            repository.getInRange(start, end)
              → SQLite: SELECT entries.*, expense_categories.name AS category_name
                        FROM entries
                        LEFT JOIN expense_categories ON entries.category_id = expense_categories.id
                        WHERE entries.deleted_at IS NULL
                          AND entries.occurred_at >= start AND entries.occurred_at < end
                        ORDER BY occurred_at ASC, created_at ASC
            → zero-fills 7 local days; sums income and expense per day
            → computes totalIncome, totalExpense, and totalNet
      → GetRecentEntries(limit: 3):
            repository.getRecent(limit: 3)
              → SQLite: same join, WHERE deleted_at IS NULL
                        ORDER BY occurred_at DESC, created_at DESC LIMIT 3
      → DashboardBloc emits success with summary and up to 3 recent entries
      → DashboardView renders the summary cards, chart, and entry rows
```

While the first load is running, the screen shows a spinner. If a later refresh is running, the
existing cards, chart, and list stay visible until the new data arrives.

If the summary fails and there is no existing data, the view shows a full-screen error with
**Retry**. If a refresh fails after data is already on screen, the existing data stays visible with
an inline error banner and **Retry**. A recent-entries failure keeps the freshly loaded summary
visible with the same banner.

---

## 4. Flow 2 — saving a new entry from the dashboard

```text
User taps "+" on the dashboard
  → showEntryFormSheet(context) opens EntryFormSheet
  → user saves → sheet pops with EntryFormResult.saved
  → DashboardView:
        1. adds DashboardDataRequested to refresh summary, chart, and recent entries
        2. shows the "Entry saved" snackbar
```

The same `entries` data is used everywhere; the dashboard never writes to the database itself.

---

## 5. Flow 3 — editing or deleting an entry from a row

```text
User taps a recent entry row (or an All entries row)
  → showEntryFormSheet(context, entry: entry)
  → user updates or deletes → sheet pops with EntryFormResult.updated or .deleted
  → DashboardView / AllEntriesView:
        1. adds its DataRequested event to reload
        2. shows "Entry updated" or "Entry deleted" snackbar
  → if the user dismisses the sheet (result == null), no event is sent and no snackbar appears
```

See `docs/features/add-entry-flow.md` for the edit/delete/no-op details inside the sheet.

---

## 6. Flow 4 — opening "See all"

```text
User taps "See all"
  → go_router goes to /entries (switches to the Entries bottom-nav tab) → AllEntriesPage
      → creates AllEntriesBloc with GetAllEntries
      → adds AllEntriesDataRequested
      → SQLite: SELECT ... LEFT JOIN expense_categories ...
                WHERE deleted_at IS NULL
                ORDER BY occurred_at DESC, created_at DESC
      → AllEntriesView shows loading (RotatingLogo) / error+Retry / empty / list states
      → kind chips and date range filter the cached list via FilterEntries
      → tapping a row opens the edit sheet; non-null result reloads (keeping filters) and shows a snackbar
```

See `docs/features/all-entries.md` for the filter details.

---

## 7. Edge cases already handled

| Situation | Behavior |
| --- | --- |
| No entries in the last 7 days | The chart shows seven zero points; the recent list shows "No entries yet"; summary cards show `৳0`. |
| Entries soft-deleted | Every query filters `deleted_at IS NULL`, so they never appear in the chart, recent list, or all-entries list. |
| Entry occurred exactly at range start | Included (`occurred_at >= start`). |
| Entry occurred exactly at range end (next midnight) | Excluded (`occurred_at < end`). |
| Multiple entries on the same day | Amounts are added separately into the day's `income` and `expense` buckets. |
| Expense greater than income | Net card shows a negative signed amount (`-৳…`); per-day net can also be negative. |
| Net is exactly zero | Net card shows `৳0` (no plus/minus). |
| Week crosses a month or year boundary | Dates are built with local `DateTime` arithmetic, so the seven-day window stays correct. |
| Last three entries includes older entries | Only the three newest active entries are returned; the rest are on the **See all** screen. |
| Database read fails | The bloc calls `addError` and emits a failure state with the `Failure`; the view maps the type to a message and offers **Retry**. |
| Refresh fails after data is already on screen | Existing data stays visible with an inline error banner and **Retry**. |
| Amount is large | The chart axis uses compact Taka labels, and tooltips/cards use the shared money formatter. |
| Money formatting | Whole Taka (`int`) only; no floating-point money anywhere. |
| Category renamed | Entry list joins the live category row, so the new name shows on the next load. |

---

## 8. Tests that protect this feature

| Test file | What it proves |
| --- | --- |
| `test/features/dashboard/domain/usecases/get_last_seven_days_summary_test.dart` | Seven-day bounds, zero-filling, summing same-day income and expenses, totals/net, month boundary, ignoring outside entries, failure pass-through. |
| `test/features/entries/domain/usecases/get_recent_entries_test.dart` | Limit forwarding, non-positive limit, failure pass-through. |
| `test/features/entries/domain/usecases/get_all_entries_test.dart` | Repository forwarding and failure pass-through. |
| `test/features/entries/data/datasources/entry_local_data_source_test.dart` | Range boundaries/order, soft-delete filtering, category-name join, recent limit/order, all-entries order. |
| `test/features/entries/data/repositories/entry_repository_impl_test.dart` | Repository methods return `Right` on success and map exceptions to failures, including update/delete not-found. |
| `test/features/dashboard/presentation/bloc/dashboard_bloc_test.dart` | Loading → success, summary failure, recent failure, and retaining data while refreshing. |
| `test/features/dashboard/presentation/views/dashboard_view_test.dart` | Summary cards, two-series chart and recent rows render; loading/error/empty/retry; See all navigation; tapping a recent row opens the prefilled edit sheet; update/delete reload and snackbar; dismiss does nothing. |
| `test/features/entries/presentation/bloc/all_entries_bloc_test.dart` | Loading → success and failure; kind/date range filters; clear filters; filter persistence across reloads. |
| `test/features/entries/presentation/views/all_entries_view_test.dart` | Mixed signed rows with categories; RotatingLogo loader; filters render and dispatch events; filtered empty state; date picker opens; edit sheet update/delete reload + snackbar; dismiss no reload. |
| `test/features/entries/domain/usecases/filter_entries_test.dart` | Kind and inclusive local-date filtering, open bounds, combined filters, reversed range. |
| `test/core/utils/money_formatter_test.dart` | Base, signed income/expense, net (positive, negative, zero), and compact axis formatting. |

Run everything with `fvm flutter test`.

---

## 9. How to extend it later

- **Range selector (Day / Week / Month / Custom):** add a range to `DashboardState`, a new event
  to change it, and generalize `GetLastSevenDaysSummary` (or add a sibling use case) to read the
  chosen range. The repository already supports arbitrary `getInRange(start, end)`.
- **Per-day grouped list / averages:** compute in a domain use case from the same range entries,
  then render new cards or sections in `DashboardView`.
- **Chart variants:** swap `LineSeries` or add series in `WeeklyIncomeChart`; the
  `DailySummary` mapping stays the same.
- **Filters by category:** add a query parameter to `getInRange`/`getAll` and a state filter;
  the category join is already present.
