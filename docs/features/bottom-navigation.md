# Feature walkthrough: bottom navigation

This document explains how the main screens of Burrr are reached. After the first launch, the
app always shows a bottom navigation bar with three destinations: **Dashboard**, **Entries**,
and **Settings**.

---

## 1. What the user sees

1. A Material 3 navigation bar sits at the bottom of the screen with three labelled icons:
   - **Dashboard** (`/`) — weekly income chart, recent payments, and the add-entry FAB.
   - **Entries** (`/entries`) — the existing **All payments** screen with every active entry.
   - **Settings** (`/settings`) — app settings, currently the dark/light mode switch.
2. Tapping a destination switches to that screen and highlights the matching icon.
3. Tapping the already-selected destination returns that tab to its first page.
4. Each destination keeps its own navigation state because the shell uses
   `StatefulShellRoute.indexedStack`; switching tabs does not rebuild the other tabs from
   scratch.
5. On the dashboard, tapping **See all** in the recent payments section switches to the
   **Entries** tab (`context.go('/entries')`) rather than pushing a duplicate screen on top of
   the shell.

---

## 2. The pieces and where they live

| File | Role |
| --- | --- |
| `lib/app/shell/app_shell_page.dart` | Hosts the `NavigationBar` and the active `StatefulNavigationShell` branch. Uses `NavigationDestination` labels from `AppStrings` and calls `goBranch` on tap. |
| `lib/app/router/app_router.dart` | Declares one `StatefulShellRoute.indexedStack` with three `StatefulShellBranch` entries: dashboard, entries, settings. |
| `lib/app/router/app_routes.dart` | Route path constants: `/`, `/entries`, `/settings`. |
| `lib/features/dashboard/presentation/views/dashboard_view.dart` | Inner `Scaffold` for the dashboard; **See all** navigates to the Entries tab. |
| `lib/features/entries/presentation/pages/all_entries_page.dart` | Page for the Entries branch (unchanged from the All payments feature). |
| `lib/features/settings/presentation/pages/settings_page.dart` | Page for the Settings branch. |
| `lib/core/constants/app_strings.dart` | Destination labels (`navEntries`, `navSettings`, reused `dashboardTitle`) and settings text. |

---

## 3. Navigation flow

```text
App starts at "/" (Dashboard)
  → GoRouter builds StatefulShellRoute.indexedStack
      → AppShellPage wraps the active branch in a Scaffold
      → NavigationBar selectedIndex = navigationShell.currentIndex (0)
      → branch 0 shows DashboardPage (inner Scaffold with AppBar, chart, FAB)

User taps "Entries" (index 1)
  → AppShellPage calls navigationShell.goBranch(1, initialLocation: false)
  → GoRouter switches the visible branch to /entries
  → AllEntriesPage creates AllEntriesBloc and loads entries
  → NavigationBar highlights index 1

User taps "Settings" (index 2)
  → navigationShell.goBranch(2, initialLocation: false)
  → SettingsPage renders SettingsView with the saved theme state

User taps the selected tab again
  → goBranch(index, initialLocation: true)
  → that branch returns to its root location
```

---

## 4. Edge cases

- Every branch keeps its own inner `Scaffold`, so each screen owns its own app bar and FAB
  without duplicating the bottom navigation bar.
- The Settings screen depends on the app-wide `ThemeCubit`, which is provided above
  `MaterialApp.router` in `BurrrApp`, so changing the theme updates the shell and every branch
  immediately.
- **See all** uses `context.go`, so it selects the Entries tab instead of stacking a new route
  above the bottom bar.

---

## 5. Tests

| Test | Coverage |
| --- | --- |
| `test/app/shell/app_shell_page_test.dart` | Renders the three destinations, starts on the dashboard, and switches between dashboard, entries, and settings when tapped. |
| `test/features/dashboard/presentation/views/dashboard_view_test.dart` | **See all** still navigates to the `/entries` location. |
| `test/features/entries/presentation/views/all_entries_view_test.dart` | Entries screen states remain unchanged inside the new shell route. |
