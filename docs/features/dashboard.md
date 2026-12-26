# Feature walkthrough: dashboard

This document explains, in plain language, what the dashboard shows and how the pieces work
together. The dashboard is the first screen in the app (`/`). It answers two questions at a
glance: how much income came in over the last seven days, and what were the last three payments?

---

## 1. What the user sees

1. The app opens on a screen titled **Dashboard**.
2. A card titled **Last 7 days income** shows a line graph with one point for each of the last
   seven local calendar days, ending today. Days with no income sit on the zero line.
   - The horizontal axis shows three-letter weekday names (for example `Mon`).
   - The vertical axis starts at zero and uses compact Taka labels (`৳1K`).
   - Tapping a point shows a tooltip with the day and the exact amount (for example
     `25 Dec · ৳2,500`).
3. Below the chart is a **Recent payments** heading with a **See all** button on the right.
4. Up to three payment rows appear under the heading. Each row shows:
   - a payment-mode icon (cash, card, or mobile banking);
   - the amount in Taka, for example `৳2,500`;
   - the note when one was entered, and the payment-mode name;
   - when the payment happened, for example `25 Dec, 9:30 AM`.
5. If there are no payments yet, the list shows **No payments yet**.
6. Tapping **See all** switches to the **Entries** tab (`/entries`), which lists every active
   payment, newest first, with the same row layout. The bottom navigation has three tabs:
   **Dashboard**, **Entries**, and **Settings**.
7. Tapping the **+** floating button opens the new-entry sheet. After saving, the dashboard
   reloads and shows the new payment and updated chart immediately, along with the `Entry saved`
   confirmation.

---

## 2. The pieces and where they live

The feature follows the architecture in `docs/architecture.md`: presentation → domain ← data.

| File | Role |
| --- | --- |
| `lib/features/dashboard/presentation/pages/dashboard_page.dart` | Creates `DashboardBloc`, provides it to the view, and requests the first load. |
| `lib/features/dashboard/presentation/views/dashboard_view.dart` | Draws the scaffold, loading/error states, chart card, recent payments header, payment rows, and the FAB. Reloads data after a new entry is saved. |
| `lib/features/dashboard/presentation/bloc/dashboard_bloc.dart` | Handles `DashboardDataRequested`: loads weekly totals and the last 3 payments, then emits success or failure. |
| `lib/features/dashboard/presentation/bloc/dashboard_event.dart` | Sealed event: `DashboardDataRequested`. |
| `lib/features/dashboard/presentation/bloc/dashboard_state.dart` | One state class with `DashboardStatus` (`initial`, `loading`, `success`, `failure`), the weekly points, recent entries, and optional `Failure`. |
| `lib/features/dashboard/presentation/widgets/weekly_income_chart.dart` | The Syncfusion line chart with category labels, compact Taka axis, markers, and a formatted tooltip. |
| `lib/features/dashboard/presentation/widgets/recent_payment_tile.dart` | One payment card in the recent list. |
| `lib/features/dashboard/domain/entities/daily_income.dart` | Domain value: a local date and the whole Taka received that day. |
| `lib/features/dashboard/domain/usecases/get_last_seven_days_income.dart` | Computes the seven-day window from a clock, asks the repository for entries in range, and buckets them per local day, zero-filling empty days. |
| `lib/features/entries/domain/usecases/get_recent_entries.dart` | Returns up to `limit` recent active entries (the dashboard asks for 3). |
| `lib/features/entries/domain/usecases/get_all_entries.dart` | Returns every active entry for the **See all** screen. |
| `lib/features/entries/domain/repositories/entry_repository.dart` | Repository contract: `add`, `getAll`, `getRecent`, `getInRange`. |
| `lib/features/entries/data/datasources/entry_local_data_source.dart` | SQLite queries filtering `deleted_at IS NULL`, ordering by `occurred_at`, applying ranges and limits. |
| `lib/features/entries/data/repositories/entry_repository_impl.dart` | Wraps the data source with `BaseRepository.execute` so exceptions become `Failure`s. |
| `lib/features/entries/presentation/pages/all_entries_page.dart` | Creates `AllEntriesBloc` for the `/entries` route. |
| `lib/features/entries/presentation/views/all_entries_view.dart` | Loading, error, empty, and list states for all payments. |
| `lib/features/entries/presentation/bloc/all_entries_bloc.dart` | Handles `AllEntriesDataRequested` and exposes `AllEntriesState`. |
| `lib/features/entries/presentation/widgets/entry_payment_tile.dart` | Payment card used by the all-payments list. |
| `lib/app/router/app_routes.dart` | Route path constants: `/`, `/entries`, `/settings`. |
| `lib/app/router/app_router.dart` | Maps the `/` and `/entries` branches (plus Settings) inside the bottom-navigation shell. |
| `lib/core/di/injection.dart` | Registers `GetRecentEntries`, `GetAllEntries`, and `GetLastSevenDaysIncome`. |
| `lib/core/constants/app_strings.dart` | Every label and message shown on these screens. |
| `lib/core/utils/money_formatter.dart` | Whole Taka formatting (`৳1,000`) and the compact chart-axis format (`৳1K`). |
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
      → GetLastSevenDaysIncome:
            clock → today (local midnight)
            start = today - 6 days, end = tomorrow
            repository.getInRange(start, end)
              → SQLite: SELECT ... WHERE deleted_at IS NULL
                        AND occurred_at >= start AND occurred_at < end
                        ORDER BY occurred_at ASC, created_at ASC
            → sums amounts per local date and fills 7 points (0 for empty days)
      → GetRecentEntries(limit: 3):
            repository.getRecent(limit: 3)
              → SQLite: SELECT ... WHERE deleted_at IS NULL
                        ORDER BY occurred_at DESC, created_at DESC LIMIT 3
      → DashboardBloc emits success with the 7 points and up to 3 entries
      → DashboardView renders the chart and payment rows
```

While the first load is running, the screen shows a spinner. If a later refresh is running, the
existing chart and list stay visible until the new data arrives.

---

## 4. Flow 2 — saving a new entry

```text
User taps "+" on the dashboard
  → EntryFormSheet opens (same flow described in docs/features/add-entry-flow.md)
  → user saves → sheet pops with true
  → DashboardView:
        1. adds DashboardDataRequested to refresh chart and recent payments
        2. shows the "Entry saved" snackbar
```

The same `Entries` data is used everywhere; the dashboard never writes to the database itself.

---

## 5. Flow 3 — opening "See all"

```text
User taps "See all"
  → go_router goes to /entries (switches to the Entries bottom-nav tab) → AllEntriesPage
      → creates AllEntriesBloc with GetAllEntries
      → adds AllEntriesDataRequested
      → SQLite: SELECT ... WHERE deleted_at IS NULL
                ORDER BY occurred_at DESC, created_at DESC
      → AllEntriesView shows loading / error / empty / list states
```

---

## 6. Edge cases already handled

| Situation | Behavior |
| --- | --- |
| No entries in the last 7 days | The chart shows seven zero points; the recent list shows "No payments yet". |
| Entries soft-deleted | Every query filters `deleted_at IS NULL`, so they never appear in the chart, recent list, or all-payments list. |
| Entry occurred exactly at range start | Included (`occurred_at >= start`). |
| Entry occurred exactly at range end (next midnight) | Excluded (`occurred_at < end`). |
| Multiple entries on the same day | Amounts are added together into one chart point. |
| Week crosses a month or year boundary | Dates are built with local `DateTime` arithmetic, so the seven-day window stays correct. |
| Last three payments includes older entries | Only the three newest active entries are returned; the rest are on the **See all** screen. |
| Database read fails | The bloc reports the error to itself and emits a failure state with the `Failure`; the view maps the type to a message and offers **Retry**. |
| Refresh fails after data is already on screen | Existing data stays visible with an inline error banner and **Retry**. |
| Amount is large | The chart axis uses compact Taka labels, and tooltips use the shared full money formatter. |
| Money formatting | Whole Taka (`int`) only; no floating-point money anywhere. |

---

## 7. Tests that protect this feature

| Test file | What it proves |
| --- | --- |
| `test/features/dashboard/domain/usecases/get_last_seven_days_income_test.dart` | Seven-day bounds, zero-filling, summing same-day entries, month boundary, ignoring outside entries, failure pass-through. |
| `test/features/entries/domain/usecases/get_recent_entries_test.dart` | Limit forwarding, non-positive limit, failure pass-through. |
| `test/features/entries/domain/usecases/get_all_entries_test.dart` | Repository forwarding and failure pass-through. |
| `test/features/entries/data/datasources/entry_local_data_source_test.dart` | Range boundaries/order, soft-delete filtering, recent limit/order, all-entries order. |
| `test/features/entries/data/repositories/entry_repository_impl_test.dart` | New repository methods return `Right` on success and map exceptions to failures. |
| `test/features/dashboard/presentation/bloc/dashboard_bloc_test.dart` | Loading → success, weekly failure, recent failure, and retaining data while refreshing. |
| `test/features/dashboard/presentation/views/dashboard_view_test.dart` | Chart and payment rows render, loading/error/empty states, retry, and See all navigation. |
| `test/features/entries/presentation/bloc/all_entries_bloc_test.dart` | Loading → success and loading → failure for the all-payments screen. |
| `test/features/entries/presentation/views/all_entries_view_test.dart` | List, loading, empty, and error/retry states. |

Run everything with `fvm flutter test`.

---

## 8. How to extend it later

- **Range selector (Day / Week / Month / Custom):** add a range to `DashboardState`, a new event
  to change it, and generalize `GetLastSevenDaysIncome` or add a new use case that reads the
  chosen range. The repository already supports arbitrary `getInRange(start, end)`.
- **Summary totals / averages:** compute them in a domain use case from the same range entries,
  then render new cards in `DashboardView`.
- **Per-day grouped list / edit entry:** add an event or route; repository already returns full
  `IncomeEntry` objects. Editing/deleting will reuse the existing outbox rules.
- **Chart variants:** swap `LineSeries` for another series in `WeeklyIncomeChart`; data mapping
  stays the same.
