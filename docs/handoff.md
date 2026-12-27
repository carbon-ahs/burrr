# Handoff — Expense tracking implementation

Written: 2026-12-27 11:03:04 +06:00

Every claim below was true when written but may have moved on. Check working
tree, test output, and docs before acting.

## Task

Implement `docs/plans/expense-tracking.md` (user asked to code it now):
income/expense entries with categories, category management, entry edit/delete,
dashboard Income/Expenses/Net summary and two-line chart, `IncomeEntry` →
`MoneyEntry` rename.

Follow:

- repo rules in `AGENTS.md` (FVM commands, `AppStrings` only, whole-Taka `int`,
  pure `domain/`, soft deletes, outbox row for every write, feature docs).
- `.agents/skills/bloc/SKILL.md` (sealed Equatable events/states, `blocTest` +
  `mocktail`, Page provides bloc, View consumes).
- **Never edit `dev_note.md`.**

## Current status

### Done — implementation + tests (all uncommitted)

- Core schema/constants/errors/strings/formatters updated:
  `database_tables.dart`, `database_migrations.dart` (schema version 1 edited
  directly: `entries.kind`, `entries.category_id`, CHECKs, index;
  `expense_categories` table with `Others` seeded at id 1, partial unique NOCASE
  index; no `is_default` column), `sync_outbox.dart`, `input_limits.dart`,
  `money_formatter.dart` (format/formatIncome/formatExpense/formatNet/compact),
  `exceptions.dart`/`failures.dart` (`CategoryInUseException/Failure(entryCount)`,
  `EntryNotFoundException/Failure`), `base_repository.dart`,
  `failure_messages.dart`, `app_strings.dart`.
- New `lib/features/expense_categories/` feature complete (entity, repository,
  4 use cases, model, local datasource, repository impl, bloc/events/state,
  page, view, tile) plus shared `lib/core/widgets/category_name_dialog.dart`.
- `lib/features/entries/` updated: `EntryKind`, `MoneyEntry` (defaults
  `kind = EntryKind.income`), add/update/delete/get-all/get-recent use cases,
  model/data source/repository, entry form bloc/events/state, sheet, view,
  all-entries state/view/tile. `income_entry.dart` deleted.
- Dashboard updated: `DailySummary`, `WeeklySummary`,
  `GetLastSevenDaysSummary`, bloc/state/page/view/chart/recent tile.
- Router/DI/settings updated: `/settings/expense-categories` nested under
  Settings, DI registrations, Expenses section + tile on SettingsView.
- Tests written/updated across `test/core/` and `test/features/` including new
  `expense_categories` feature tests and rewritten `entry_form_bloc_test.dart`,
  `entry_form_view_test.dart`, `all_entries_view_test.dart`, settings navigation
  test, dashboard tests, migration tests, use case/data/repo tests.
- `fvm dart format lib test` run.
- `fvm flutter analyze --no-pub` — **No issues found** (last verified after
  fixing all 26 test lints in the analyzer pass; note `update_entry_test.dart`
  was edited again just after for the blank-note test).

### Verification still needed

- A full `fvm flutter test` has **not yet completed cleanly** since the final
  fixes. The last full run fixed all failures except one (blank-note no-op in
  `test/features/entries/domain/usecases/update_entry_test.dart`), which was then
  fixed to use an original entry whose note is `'   '` and call with omitted
  note. The follow-up full `fvm flutter test` was interrupted by the user.
- Known individual test suites that passed before the last fix:
  - `expense_categories_bloc_test.dart`, `expense_categories_view_test.dart`
  - `entry_form_bloc_test.dart`, `entry_form_view_test.dart`
  - `all_entries_view_test.dart`, `settings_view_test.dart`
  - `dashboard_view_test.dart`
  - `expense_categories` datasource/repo/usecase tests, `category_name_dialog_test.dart`
- Note: `fvm flutter test` ran implicit `pub get` the first time and changed 14
  dependency entries in `pubspec.lock` (`pubspec.lock` was already dirty before
  this work). Don't revert unrelated user changes blindly.

### Remaining work

1. Run `fvm flutter test` to confirm whole suite passes; fix if needed.
2. Update docs (none of these have been updated yet):
   - `README.md` — new schema version 1 shape (entries kind/category, categories
     seed), CSV contract if impacted, feature summary.
   - `docs/architecture.md` — new `expense_categories` feature, shared widget,
     updated entries/dashboard flows.
   - `docs/features/add-entry-flow.md` — add/edit/delete, kinds/categories,
     no-op edit behavior, category dialog.
   - `docs/features/dashboard.md` — Income/Expenses/Net summary, two-line chart,
     mixed recent entries, edit/delete reload + SnackBar.
   - New `docs/features/expenses.md` (or expense categories walkthrough) —
     user-visible behavior, files, data flow UI → database → UI, edge cases
     (Others protected, in-use delete blocked including soft-deleted entries,
     case-insensitive active uniqueness, no-op edit keeps `updated_at`, outbox
     writes), tests covering it.
   - Possibly `docs/features/settings.md` for new Expenses section/tile.
   - `AGENTS.md` current schema summary block (entries columns/index,
     expense_categories, seed Others id 1).
   - Optional: mark plan implemented in `docs/plans/expense-tracking.md`.
3. Re-run `fvm dart format lib test`, `fvm flutter analyze --no-pub`,
   `fvm flutter test` after doc edits (doc edits don't need format, but final
   check before reporting).
4. Report summary to user with test proof.

## Behavioral decisions already implemented (avoid regressions)

- Others category id = `1`, fixed/protected name `Others`; seeded in migration
  with timestamps 0 and no outbox row.
- Category delete blocked if ANY `entries` row references it, including
  soft-deleted entries → `CategoryInUseException(entryCount)` →
  `CategoryInUseFailure(entryCount)` → `AppStrings.categoryInUse(count)`.
- Category names validated in domain use cases (trimmed, non-empty, max
  `InputLimits.maxCategoryNameLength = 40`, injected clock); data layer enforces
  case-insensitive uniqueness among active categories, Others protection,
  active existence, and in-use check inside transaction.
- UpdateEntry: no-op edit (normalized values equal original) returns original
  entry, no DB write/outbox row; form still closes with `EntryFormResult.updated`.
  Compare `occurredAt` by epoch millis; blank/null notes normalized equivalent.
- MoneyEntry defaults `kind = EntryKind.income`.
- Raw SQL in `EntryLocalDataSource` LEFT JOINs `expense_categories` for
  `category_name`; all/recent order `occurred_at DESC, created_at DESC`, range
  query orders `ASC`.
- EntryFormView uses `BlocConsumer` to pop with `EntryFormResult`
  (`saved`/`updated`/`deleted`) when status becomes success; category dialog
  nested provider closes on `categoryDialogStatus == success`; delete
  confirmation dialog in view dispatches `EntryFormDeleteRequested` only on
  confirm. Dashboard/AllEntries open `showEntryFormSheet` on row tap and reload
  on non-null result with SnackBar (`entrySaved`/`entryUpdated`/`entryDeleted`).

## Useful commands

```bash
fvm flutter analyze --no-pub
fvm flutter test
fvm flutter test test/features/entries/presentation/views/entry_form_view_test.dart
fvm dart format lib test
```

If FVM hangs updating git mirror: `fvm config --no-use-git-cache --no-update-check`.

## Suggested skills for next agent

- `bloc` skill (`.agents/skills/bloc/SKILL.md`) — if any bloc/test changes needed.
- `ponytail` skill — for minimal, sensible remaining edits/review.
