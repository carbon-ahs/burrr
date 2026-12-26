# Plan: Android quick-add home screen widget

Status: implemented with the custom bridge route (no new Flutter package). See
`docs/features/quick-add-widget.md` for the walkthrough of what was actually built; this
file is kept as the original plan.

## Goal

A small home screen widget that adds an income entry without opening the app:

- an amount field showing the entered amount;
- a `+` button that saves the amount as a new entry;
- digits can be entered in the widget itself;
- nothing in the widget opens Burrr (no launch activity, no deep link).

## Hard Android limitation: no real textbox in a widget

Android home screen widgets are built from `RemoteViews`, which does **not** support
`EditText` and cannot receive soft-keyboard input. A literal textbox with the system
keyboard is not possible in a widget. Anyone who says otherwise is opening an Activity
over the home screen.

The two possible ways to satisfy "enter amount in the widget, `+` saves, no app opening":

1. **Recommended — in-widget number pad.** The amount field is a styled `TextView`
   showing the typed digits. Below it are small widget buttons: `0`–`9` and backspace.
   The `+` button saves. Every tap is handled by broadcasts; the Flutter UI never opens.
2. **Alternative — small input dialog Activity.** Tapping the field opens a tiny
   number-pad dialog over the home screen, saves, and closes. It never shows the app,
   but it is technically an Activity and briefly overlays the home screen. Rejected
   for now because it goes against "no app opening".

This plan uses option 1.

## Widget layout

Roughly 4×2 cells, resizable horizontally:

```text
┌─────────────────────────────┐
│  Amount          [   1 250] │   <- TextView, styled like a field
│  1   2   3   [ + ]          │
│  4   5   6                  │
│  7   8   9                  │
│  ⌫   0                      │
└─────────────────────────────┘
```

- Amount starts empty, shows a placeholder like `0` and a "Amount" label.
- Digits are whole Taka; no decimal point.
- Input is capped (e.g. 9 digits and the app's amount limit); extra digits are ignored.
- `+` is visually disabled when the amount is empty or zero and ignores taps.
- After a successful save the pending amount resets to empty and the widget shows a
  brief "Saved" confirmation, then the normal amount view again.

Only `RemoteViews`-supported views are used (`TextView`, `Button`, `LinearLayout`,
`FrameLayout`, etc.). No Flutter widgets are involved.

## How taps work (no app opening)

All taps use broadcast `PendingIntent`s targeted at explicit app components, never
`getActivity`. The app's main Flutter UI is never launched.

Two kinds of tap:

- **Digits and backspace — handled natively in Kotlin.** Fast, no Flutter isolate
  needed. The provider appends or removes a digit, saves the buffer for that
  widget id in SharedPreferences, and re-renders the widget's display and `+` state.
- **`+` — handled by a Dart background callback.** The broadcast reaches the
  background receiver (provided by `home_widget`, or by our own receiver plus
  engine start if we do not add the dependency). It runs a Dart entry point in a
  background isolate, which writes the entry to the database and updates the widget.

```text
digit / backspace tap
  -> broadcast -> QuickAddWidgetProvider.kt
       -> update press buffer + TextViews in place (instant)

+ tap
  -> broadcast -> background receiver
       -> Dart background isolate starts
            -> reads pending amount for this appWidgetId
            -> AddEntry use case (sqflite, sync_outbox row in the same transaction)
            -> clears pending amount
            -> saves confirmation state
       -> provider redraws widget
```

Edge cases:

- **Save failure:** keep the typed amount, mark an error state for that widget id,
  show a short error indication; the user can tap `+` again. The Dart handler logs
  with `addError`-style reporting and does not crash the isolate.
- **Double tap on `+`:** ignore taps while a save for that widget is in progress
  (native "busy" flag per widget id) so the same amount is not saved twice.
- **Multiple widget instances:** all state is keyed by `appWidgetId`. Remove keys in
  `onDeleted`.
- **Widget re-added / device reboot:** missing state means an empty amount field;
  the widget renders with no data instead of crashing.
- **App in foreground:** the user can add via the widget while Burrr is already
  open. Background write is a separate sqflite connection; the visible lists refresh
  when their refresh/load events run or when the app resumes. Add an on-resume
  refresh check if this turns out to be visible.
- **Payment mode, date, note:** widget entries use `cash`, "now" as `occurredAt`,
  and no note. No picker in the widget.

## Entry creation

Reuse the existing entry domain:

- The `AddEntry` use case and `EntryRepository.add` already exist and handle the
  database insert plus `sync_outbox` row in one transaction. Do not write raw SQL
  from Kotlin.
- Input validation (whole Taka, greater than zero) lives in one domain-level helper
  or use case used by both the widget handler and the normal form, not duplicated in
  the background handler or in Kotlin.
- Kotlin never touches the database; it only manages the digit buffer and widget
  rendering.

## Flutter background isolate rules

- Entry point is a top-level function annotated `@pragma('vm:entry-point')`.
- Initialise bindings and plugins the same way the app does, with no widget tree and
  no `BuildContext`. DI must be registrable headlessly (check `injection.dart` does
  not require Flutter UI during setup; adjust registration helpers so the app and
  the background isolate share the same registrations).
- The handler calls domain use cases through DI. No bloc is required for the
  one-shot save because there is no UI state stream; keep the handler thin and put
  all logic in the use case. Bloc conventions still apply to any Flutter UI code.
- No user-facing string literals in Dart blocs or UI. Native widget labels,
  placeholders, confirmations and content descriptions live in Android
  `res/values/strings.xml`. If any text comes from Dart, it comes from `AppStrings`.

## Money

- Whole Taka `int` everywhere in Dart and in storage.
- The widget buffer holds raw digits and converts to `int` at save time; no money
  formatting in Kotlin, no `double`.

## Feature layout (Dart)

New area under `lib/features/home_widget/`, mirrored in
`test/features/home_widget/`:

```text
lib/features/home_widget/
  domain/
    usecases/            # quick-add validation / add pending amount if not covered
                         # by the existing AddEntry use case
  data/
    datasources/         # background interaction bridge (home_widget callback
                         # registration + pending amount read/clear)
    repositories/        # only if a repository abstraction adds value; otherwise
                         # keep the bridge thin around use cases + platform channel
  presentation/
    quick_add_handler.dart   # background callback entry point + thin orchestration
```

No Flutter Page/View/Cubit is needed: the widget is the view and each interaction is
a one-shot background action, not a stream of UI state.

## Dependency decision (still open)

- **Option A:** add `home_widget`. Provides background interaction callbacks and
  widget updates. Requires owner approval (AGENTS.md rule 7).
- **Option B:** no new dependency: our own Kotlin broadcast receiver plus
  `SharedPreferences` plus a `MethodChannel` / background Dart engine hook.
  More native code and more failure modes around starting the Dart isolate.

The digit/backspace handling and the `+` receiver can start native-only either way;
the difference is how the `+` broadcast triggers Dart and how the widget is refreshed.

## Native Android pieces

All under `android/app/src/main/`:

1. `res/xml/quick_add_widget_info.xml` — provider metadata (size, resize mode,
   preview).
2. `res/layout/quick_add_widget.xml` — amount display, digit buttons, backspace,
   `+`.
3. `kotlin/.../QuickAddWidgetProvider.kt`:
   - `onUpdate`: render from per-widget SharedPreferences state; attach broadcast
     `PendingIntent`s with unique request codes / data URIs per widget and button;
   - digit/backspace actions: update buffer and re-render;
   - `+` action: set busy flag and forward to the Dart background handler;
   - `onDeleted`: clear per-widget state.
4. `AndroidManifest.xml`: receiver registered with `android:exported="true"` where
   required, `ACTION_APPWIDGET_UPDATE` filter, provider `meta-data`.
5. `res/values/strings.xml`: labels, placeholders, confirmations, accessibility text.
6. PendingIntent flags set for the target Android version (`FLAG_IMMUTABLE` /
   `FLAG_UPDATE_CURRENT` as appropriate).

## Testing

A change is not done until `fvm flutter analyze` is clean and `fvm flutter test` passes.

- Unit tests for validation and quick-add use case: normal amount, zero, over limit,
  max digits.
- Tests for the background handler with mocked bridge/repository where practical.
- Kotlin unit tests for the digit buffer logic if we extract it into a plain class
  (append, backspace, cap, reset); otherwise manual device checks.
- `RemoteViews` rendering and background-isolate startup cannot be verified by
  `flutter test`; manual on-device checklist is required:
  add widget, type amount, backspace, save, verify entry appears in the app and in
  the database, save again, zero/empty `+`, invalid/too-long amount, multiple widget
  instances, remove widget, reboot phone, dark/light launcher, tap while app is open
  and while app is closed, verify the app never opens from any widget tap.

## Docs to update when implemented

- `docs/features/quick-add-widget.md` — plain-language walkthrough: what the user
  sees, files involved, gesture-to-database flow, edge cases, device test checklist.
- `docs/architecture.md` — if the headless DI/background isolate setup changes the
  architecture notes.
- `README.md` — only if the schema or CSV contract changes (it should not).

## Implementation order

1. Owner approves `home_widget` or chooses the dependency-free route.
2. Domain validation and quick-add logic + unit tests.
3. Audit DI and database setup for headless use in a background isolate.
4. Background Dart entry point + bridge/data source + tests.
5. Native provider, layout, metadata, manifest, strings, digit-buffer logic.
6. Wire `+` broadcast to the Dart handler and widget redraw in both success and
   failure paths.
7. Run format, analyze, tests; manual device checklist; write the feature doc.
