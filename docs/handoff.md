# Handoff — Remove soft deletes (schema stays v1)

Written: 2026-12-28 11:15:55 +06:00

Every claim below was true when written but may have moved on. Check the working
tree, test output, and current docs before acting.

## Task

Remove all soft-delete behavior from Burrr. Deleting an entry or an expense
category must permanently remove its database row, while every user-data write
still appends a `sync_outbox` row in the same transaction. The user has no
users yet and explicitly asked to keep the database at schema version 1
instead of adding a v2 migration, so the version 1 migration was edited
directly.

## Suggested skills

- **`bloc`** — mandatory per `AGENTS.md` before touching any Bloc/Cubit code or
  tests.
- **`ponytail`** — optional if making further code changes, for keeping the diff
  minimal.

## Current status

### Completed

Implementation, tests, and docs are done and verified:

- `lib/core/database/database_migrations.dart`: schema remains at version `1`
  only (no v2 migration). The v1 schema now creates `entries` and
  `expense_categories` without `deleted_at`, seeds `Others` with timestamps `0`,
  and uses a full unique case-insensitive index
  `idx_expense_categories_name` on `name COLLATE NOCASE` (no partial
  `WHERE deleted_at IS NULL` clause).
- `lib/core/database/database_tables.dart`: removed `deletedAt` constants.
- Entities/models: removed `deletedAt` and `isDeleted` from `MoneyEntry`,
  `ExpenseCategory`, `EntryModel`, and `ExpenseCategoryModel`; mappings no
  longer read or write `deleted_at`.
- `entry_local_data_source.dart`: queries no longer filter `deleted_at IS NULL`;
  update targets `WHERE id = ?`; delete uses `transaction.delete` and still
  appends the outbox delete row with the deletion timestamp
  (`deletedAt` parameter kept); missing row still raises
  `EntryNotFoundException`.
- `expense_category_local_data_source.dart`: removed all soft-delete filters and
  updates; `deleteCategory` checks row existence, counts existing entries in
  the same transaction, blocks with `CategoryInUseException(entryCount)` if
  referenced, otherwise executes `transaction.delete` and appends the outbox
  delete row. Duplicate-name checks apply to all rows.
- Use cases/repositories/bloc comments and messages updated; category rename no
  longer copies `deletedAt`; `EntryNotFoundException` comments no longer
  mention soft-deleted rows.
- Tests updated: `test/core/database/database_migrations_test.dart` expects
  schema version 1, verifies `entries` and `expense_categories` have no
  `deleted_at` column, verifies the full unique category index, and checks a
  deleted category name can be reused; `onUpgrade` ordering test remains using
  an inline fixture. `test/core/database/app_database_test.dart` still expects
  fresh `user_version` 1 and tests backup/restore with inline v1/v2 fixtures.
  Data source tests cover hard delete, repeated delete failure, category
  deletion after entries are removed, and rollback when outbox write fails;
  entry model/migration version assertions updated; stale "active" wording
  updated.
- Docs updated: `readme.md` (also present as `README.md` on this Windows
  checkout), `AGENTS.md`, `docs/architecture.md`, and feature docs for entries,
  categories, dashboard, all entries, and bottom navigation. CSV planned
  contract no longer includes `deleted_at`. Docs note that pre-release version 1
  was edited directly and old development installs with the previous v1 schema
  should clear app data once.
- Deliberately left untouched: historical design notes in `docs/plans/`,
  `docs/self-study/`, and `docs/entry-change-sync-handoff.md` still contain old
  soft-delete descriptions; `dev_note.md` was not edited.

### Verification done after the final edits

- `fvm dart format lib test` — formatted 159 files, 0 changed.
- `fvm flutter analyze` — no issues found.
- `fvm flutter test` — all 387 tests passed.

### Not done

- No commit was created; all task changes are uncommitted in the working tree.
- The `EntryRepository.delete` / `EntryLocalDataSource.deleteEntry` named
  parameter is still called `deletedAt`; it is now purely the deletion/outbox
  timestamp, not a soft-delete column. Rename only with a deliberate
  cross-cutting update if desired.
- There is no migration path from the old version 1 schema (with `deleted_at`)
  to the new version 1 schema. That is intentional for this pre-release
  instance; development devices must clear app data.

## Important context

- `AGENTS.md` says to always use FVM commands and never edit `dev_note.md`;
  future schema changes should append version 2 after release. Version 1 was
  edited directly only because the user confirmed there are no users yet.
- The working tree also contains unrelated pre-existing changes that must not
  be blindly reverted: `lib/core/constants/app_assets.dart`,
  `lib/core/constants/app_dimensions.dart`, `lib/core/constants/app_strings.dart`,
  `pubspec.yaml`, `test/features/entries/presentation/views/all_entries_view_test.dart`,
  plus an untracked `assets/images/broken_dental_tools.webp`.
  `lib/features/entries/presentation/views/all_entries_view.dart` has both
  pre-existing changes and a one-line comment edit from this task.
- `docs/handoff.md` itself is modified by writing this document.

## Suggested next steps

1. Review `git diff` and commit the soft-delete removal changes when ready.
2. If touching historical docs is desired, decide whether to rewrite
   `docs/plans/`, `docs/self-study/`, and `docs/entry-change-sync-handoff.md` or
   leave them as historical records.
3. If changing any Bloc/Cubit behavior, load the `bloc` skill first and re-run
   the FVM verification commands.
