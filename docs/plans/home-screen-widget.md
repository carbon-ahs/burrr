# Plan: Android home screen widget

Status: planned, not implemented. No code has been written for this feature yet.

## Goal

Show a small home screen widget with income figures (e.g. this month's total) and a
tap target that opens Burrr. A later version can add a quick "Add entry" button.

## Core approach

Flutter cannot draw a home screen widget with Flutter widgets. The widget is a native
Android component (`AppWidgetProvider` + `RemoteViews` XML). Flutter's job is to compute
the numbers and hand pre-formatted strings to the native side; Kotlin only renders them.

```text
Dart (Flutter)                         Android native
─────────────                          ──────────────
UI after a write / app start           Widget provider reads
  -> HomeWidgetCubit.sync()              pre-formatted strings from
    -> use case -> EntryRepository       SharedPreferences
    -> format with MoneyFormatter        and renders RemoteViews
    -> save to bridge           ──►            │
    -> trigger widget update                   │
                                               ▼
App screen (go_router)          ◄──   tap / button PendingIntent
```

## Open decision: dependency

`home_widget` is the standard Flutter package for this bridge. It is a **new dependency**
and needs owner approval before implementation (AGENTS.md rule 7).

- **Option A:** add `home_widget`. Saves/reads values in SharedPreferences and triggers
  `updateWidget`. Less code.
- **Option B:** hand-written `MethodChannel` plus `SharedPreferences` on both sides.
  No new dependency, more code.

Either way the bridge lives behind a repository/data source boundary, so switching
options only touches one file.

## Native Android pieces

All under `android/app/src/main/`:

1. `res/xml/income_widget_info.xml` — provider metadata (min size, resize mode,
   update period, preview).
2. `res/layout/income_widget.xml` — `RemoteViews` layout. Only supported views:
   `TextView`, `ImageView`, `Button`, `LinearLayout`, `FrameLayout`, etc. No custom views.
3. `kotlin/.../IncomeWidgetProvider.kt` — extends `AppWidgetProvider`:
   - `onUpdate`: read strings from SharedPreferences, build `RemoteViews`, call
     `appWidgetManager.updateAppWidget`.
   - set `PendingIntent`s for taps (deep link into the app) or button actions.
4. Register the receiver in `AndroidManifest.xml` with `android:exported="true"`
   (required on Android 12+), the `ACTION_APPWIDGET_UPDATE` intent filter, and
   `meta-data` pointing at the provider XML.
5. `res/values/strings.xml` — content descriptions, accessibility text, preview text.
   These are Android resource strings, not Dart strings.

Native side rules:

- Never format money in Kotlin; Dart sends pre-formatted strings.
- Never hardcode user-facing labels in Kotlin or in the Dart UI.
- Never open the `sqflite` database from Kotlin; it would bypass the outbox, soft
  deletes and migrations. Read only the SharedPreferences bridge.
- Save a data version/timestamp with the values; render a neutral placeholder when
  data is missing or stale.
- `updatePeriodMillis` is only a fallback (Android clamps it to 30+ minutes); do not
  rely on it for fresh numbers.

## Feature layout (Dart)

New feature under `lib/features/home_widget/`, mirrored in
`test/features/home_widget/`:

```text
lib/features/home_widget/
  domain/
    entities/            # summary entity with whole-Taka int totals
    repositories/        # HomeWidgetRepository: saveSummary -> Either<Failure, Unit>
    usecases/            # get summary for the current month
  data/
    datasources/         # platform data source: the only code touching home_widget
                         # or MethodChannel; throws AppException subtypes
    repositories/        # extends BaseRepository, maps exceptions to Failures
  presentation/
    bloc/                # HomeWidgetCubit + HomeWidgetState
```

There is no Flutter Page/View pair: the native widget layout is the view. The Page/View
rule does not apply here.

## Bloc design

- Use a **Cubit**, not a Bloc: one operation, no UI stream, no event log needed.
  Cubits are still tested with `blocTest()`.
- `HomeWidgetState`: single class with a status enum (`idle`, `syncing`, `synced`,
  `failure`) plus `copyWith`, `Equatable`.
- `HomeWidgetCubit.sync()`:
  1. emit syncing;
  2. read the summary via the domain use case (returns whole-Taka `int`);
  3. format with the shared currency formatter and `AppStrings` labels;
  4. save the string map via `HomeWidgetRepository`;
  5. emit synced, or `addError(failure)` then emit failure.
- No UI string literals in the cubit; no `double` for money anywhere.
- No bloc-to-bloc dependencies. The cubit must not listen to `EntryFormBloc` or
  `DashboardBloc`; it must not hold a long-lived stream subscription that emits from a
  callback.

## Triggering sync

Recommended for the MVP:

- Provide `HomeWidgetCubit` at app root in `lib/app/app.dart`.
- Call `sync()` once on app start so the widget recovers after a force-stop.
- After a successful write, the UI calls `context.read<HomeWidgetCubit>().sync()`.
  For example a `BlocListener` on `EntryFormBloc` success in the entry form view
  navigates and then triggers sync. That is UI-level coordination, not a bloc
  dependency. Do the same on any future delete, import or restore screen.

Trade-off accepted for now: if the app is killed, the widget updates on next launch or
next interaction, not instantly from a background write.

Later, if write paths multiply: add a change stream to `EntryRepository` and have an
app-level listener call `sync()`. Keep the subscription out of the cubit.

## Interactivity

- MVP: tapping the widget deep-links into the app, e.g. a `PendingIntent` with a URI
  handled by `go_router`. Simplest is to open the dashboard; opening the add-entry flow
  needs a route for it (today the form is presented as a sheet from the dashboard).
- Later: a "＋ Add entry" button. Two options:
  - same deep link into the add-entry screen (safe, simple);
  - a broadcast handled by the provider that invokes a Dart background callback
    (`@pragma('vm:entry-point')`). That isolate must initialise its own dependencies
    and plugins (`sqflite`, DI, etc.), so it is noticeably more work.

## Money, dates and strings

- The domain use case returns whole Taka as `int`; the cubit formats once with the
  shared currency formatter before saving to the bridge. Kotlin never formats money.
- Use `AppStrings` for every label that ends up on the widget, including the month
  label if shown.
- Store pre-formatted strings in the bridge, keyed by simple names, with a timestamp.

## Tests

A change is not done until `fvm flutter analyze` is clean and `fvm flutter test` passes.

- `blocTest` for `HomeWidgetCubit.sync()` success and failure paths, with `mocktail`
  mocks of the use case and `HomeWidgetRepository`; `build:` returns a fresh cubit per
  test.
- Unit test for the summary use case: month boundaries, empty month, whole-Taka totals.
- Data source test against a fake platform channel (no device needed).
- Manual/device check: add widget, verify display, resize, dark mode, tap opens app,
  and widget updates after adding an entry.

## Docs to update when implemented

- `docs/features/home-screen-widget.md` — user-facing walkthrough (what the user sees,
  files involved, data flow, edge cases, tests).
- `docs/architecture.md` — if the feature changes the overall architecture.
- `README.md` — only if the schema or CSV contract changes (it should not).

## Implementation order

1. Ask owner: approve `home_widget` or use `MethodChannel`.
2. Add domain entity, repository contract and use case + tests.
3. Add data source and repository implementation + tests; register in
   `lib/core/di/injection.dart`.
4. Add `AppStrings` entries for widget labels.
5. Add `HomeWidgetCubit` and state + `blocTest`s.
6. Native: provider XML, layout, `AppWidgetProvider`, manifest receiver, strings.
7. Wire the cubit into `app.dart` and the write-success path.
8. Add deep link for widget tap.
9. Run format, analyze, tests; write the feature walkthrough doc.
