# Self-study: making sure Burrr data survives updates

Simple notes to come back to later. We are learning this one step at a time.

---

## The goal

A doctor installs Burrr today on schema version 1. Six months later the Play Store
gives them a new app version with schema version 5. Their entries and categories
must still be there, even if:

- they skipped versions 2, 3, and 4,
- a migration fails halfway through,
- a migration "succeeds" but leaves the database broken,
- the phone restored an old backup, or a newer database is opened by an older app.

1. **Freeze a real "before update" database as a test fixture.**
2. **Make the migration list refuse to skip versions.**
3. **Check the result after migrating, and restore if the check fails.**
4. (upcoming)
5. (upcoming)

More steps will be added as we go.

---

## Step 1: Keep a real "before update" database as a test file

Right now our upgrade test uses a fake `notes` table. That proves nothing about
Burrr's real data.

So we keep one real version-1 database snapshot for tests, containing:

- a few income entries,
- a few expense entries with categories,
- a soft-deleted entry (and category),
- a few outbox rows.

We save it in the tests folder and never edit it. Every future schema version
gets a new frozen snapshot before it ships.

Then, whenever a migration is added, a test opens that old snapshot, upgrades it,
and checks every row is still there.

Why this is first: without a real old database to test against, "data survives
updates" is just hope.

---

## Step 2: Make the migration list refuse to skip versions

**The problem:** if the app is on version 1 and the code has migrations for 1 and
3 but 2 is missing, the current runner just runs 3. The app then thinks the
database is up to date when it is not.

**The fix:** before an upgrade starts, check that there is a migration for every
version from `old + 1` up to `new`. Also check that version numbers start at 1,
are unique, and have no gaps.

If anything is missing or duplicated, stop before touching the database and
throw a clear error. A developer mistake then shows up in tests instead of on a
user's phone.

---

## Question: what if a user on v1 jumps straight to an app with v5?

Short answer: the user does **not** need to install v2, v3, and v4 first.

On the first launch of the v5 app:

1. The app reads `user_version = 1`.
2. It takes **one** backup (`burrr_v1_...db`).
3. SQLite calls `onUpgrade(old = 1, new = 5)`.
4. The migration runner runs migrations **2, then 3, then 4, then 5**, in
   order, in one go.
5. If any step throws, the whole upgrade rolls back and the v1 backup is
   restored.

Each migration just moves the schema from the previous version to the next.
They chain together.

Two consequences:

- Migrations must be pure SQL/schema work. We cannot assume "the v2 app ran and
  fixed something in Dart or SharedPreferences" in between.
- Migration 3 must work on the schema left by migration 2, even if that schema
  was never shipped to this particular user's phone.

With Step 2, the runner first confirms that migrations 2, 3, 4, and 5 all exist
before running any of them.

---

## Question: how do we test migrations?

Tests never touch the live app database. They copy a frozen snapshot into a
temporary folder and upgrade the copy.

**What we keep in `test/fixtures/`:**

- A frozen v1 schema plus sample data as SQL (entries, categories, soft-deleted
  rows, outbox).
- Whenever we ship a new schema (say v2), we save a frozen v2 snapshot too. Old
  fixtures are never edited.

**What each upgrade test does:**

1. Create a temporary folder.
2. Build a database there from the frozen v1 snapshot, with `user_version = 1`.
3. Open it through the same `DatabaseMigrations` the app uses, using the latest
   version (for example 5).
4. Assert:
   - `user_version` is 5,
   - every expected row is still there and unchanged,
   - `PRAGMA integrity_check` returns `ok`,
   - indexes, constraints, and the `Others` category still exist.
5. Delete the temporary folder.

We run this for every snapshot we have ever shipped: v1→latest, v2→latest, and
so on.

**Failure tests matter just as much:**

- A migration that throws partway: the temporary v1 file must come back intact
  from the backup, and all original rows must still be readable.
- A migration list with a gap: opening fails before the temporary database is
  touched.
- A file whose `user_version` is newer than the app: opening fails and the file
  is left untouched.

Run them with:

```bash
fvm flutter test test/core/database
```

That is the safety net: if a future migration drops or changes data, these tests
fail on our machine before the update reaches a doctor's phone.
