# Feature walkthrough: quick-add home screen widget

Status: implemented (Android only). A home screen widget for recording a payment in one
tap, without opening Burrr.

---

## 1. What the user sees

The widget is a compact card with a 3×3 grid of controls:

- **Header:** "Quick add" on the left; a status message on the right (`Saving…`,
  `Saved ৳1,200`, or `Could not save`).
- **Amount row:** a large amount field showing the running total (starts at `৳0`) and a
  teal **+** button beside it.
- **Quick-amount chips:** `+1000`, `+500`, `+200`, `+100`, `+50`.
- **Clear chip:** resets the displayed amount to `৳0`.

How it behaves:

1. Add it from the launcher's widget picker: long-press the home screen → **Widgets** →
   **Burrr quick add** (the picker preview shows the real layout).
2. Tap amount chips to add them to the displayed number. For example,
   `+1000`, `+500`, `+50` shows `৳1,550`. The amounts are the same quick-add chips used
   in the app's **New entry** sheet.
3. Tap **Clear** to reset the amount to `৳0`.
4. Tap **+**. The status shows `Saving…`. On success the amount clears to `৳0` and the
   status shows `Saved ৳1,550`. On failure the typed amount stays and the status shows
   `Could not save`, so the user can simply tap **+** again.
5. **Burrr never opens** from the widget. Saving happens in the background through the
   same database and `AddEntry` use case as the in-app form.

Widget entries are saved with payment mode **cash**, the **current time**, and **no note**.

The widget is resizable horizontally and vertically; the header stays fixed while the
amount row and both chip rows share the remaining height, so it stretches cleanly at any
size. It supports light and dark system themes.

Android does not allow `EditText` or the system keyboard inside a home screen widget, so
the amount is built from quick-add chips instead of free typing.

---

## 2. Adding the widget to a phone

1. Install the app (`fvm flutter run` or install a built APK) and open it once if needed.
2. Long-press an empty area of the home screen, tap **Widgets**, find **Burrr** or
   **Burrr quick add**, and add it.
3. Resize the widget by long-pressing and dragging its handles; the grid scales with it.

---

## 3. The pieces and where they live

### Android native (widget UI and bridge)

| File | Role |
| --- | --- |
| `android/app/src/main/res/layout/quick_add_widget.xml` | Wide (3-column) `RemoteViews` layout: header, amount field, `+` button, and the two chip rows (`+1000/+500/+200`, `+100/+50/Clear`). Weighted rows make it resize vertically. |
| `android/app/src/main/res/layout/quick_add_widget_compact.xml` | Narrow (2-column) layout used when the widget is resized under 220dp wide; same view IDs, five stacked rows (`+1000/+500`, `+200/+100`, `+50/Clear`). |
| `android/app/src/main/res/xml/quick_add_widget_info.xml` | Provider metadata (resizable down to 2 columns / 170dp tall; preview layout on Android 12+ via `xml-v31`). |
| `android/app/src/main/res/drawable/widget_*.xml` | Rounded card, amount field, chips, and `+` button backgrounds and ripples. |
| `android/app/src/main/res/values/colors.xml`, `values-night/colors.xml` | Light and dark widget colours. |
| `android/app/src/main/res/values/strings.xml` | Every label, amount chip, description, and status shown by the widget. |
| `kotlin/.../quickaddwidget/QuickAddWidgetState.kt` | Pending amount (capped at `999,999,999`), status enum, add/clear rules, and busy timeout. |
| `kotlin/.../quickaddwidget/QuickAddWidgetStore.kt` | Per-widget state in `SharedPreferences` (`pending_amount_<id>`, `status_<id>`, `busy_at_<id>`, `last_amount_<id>`). |
| `kotlin/.../quickaddwidget/QuickAddWidgetRenderer.kt` | Builds `RemoteViews`, chooses the 3-column or 2-column compact layout from the widget's width, formats the amount with `৳` and grouping, and attaches broadcast `PendingIntent`s for the chips, Clear, and `+`. |
| `kotlin/.../quickaddwidget/QuickAddWidgetSaver.kt` | Starts a short-lived headless `FlutterEngine` for a `+` tap and finishes the save. |
| `kotlin/.../quickaddwidget/QuickAddWidgetProvider.kt` | `AppWidgetProvider`: lifecycle callbacks, native chip/Clear handling, and routing `+`. |
| `android/app/src/main/AndroidManifest.xml` | Registers the receiver (`android:exported="false"`) with the `APPWIDGET_UPDATE` filter and provider metadata. |

### Dart (save logic)

| File | Role |
| --- | --- |
| `lib/main.dart` | Defines the `@pragma('vm:entry-point')` `quickAddWidgetMain` entry point so the headless isolate can start. |
| `lib/features/home_widget/quick_add_widget_entrypoint.dart` | Initialises bindings and Dart plugins, configures dependencies, runs the handler, and reports failure if anything throws. |
| `lib/features/home_widget/presentation/quick_add_widget_background_handler.dart` | Reads the pending amount, saves it through `AddQuickEntry`, and reports success/failure back to Android. |
| `lib/features/home_widget/domain/usecases/add_quick_entry.dart` | Calls the existing `AddEntry` with cash / now / no note. |
| `lib/features/home_widget/domain/entities/quick_add_request.dart` | `widgetId` + `amount` value object. |
| `lib/features/home_widget/domain/repositories/quick_add_widget_repository.dart` | Bridge contract used by the handler. |
| `lib/features/home_widget/data/datasources/quick_add_widget_platform_data_source.dart` | `MethodChannel` `burrr/quick_add_widget`: `getPendingRequest` and `completeSave`. |
| `lib/features/home_widget/data/repositories/quick_add_widget_repository_impl.dart` | Maps bridge exceptions to `Failure`s through `BaseRepository`. |
| `lib/core/di/injection.dart` | Registers the quick-add use case, data source, repository, and handler. |
| `lib/core/error/exceptions.dart`, `lib/core/repository/base_repository.dart` | `WidgetBridgeException` mapped to `UnexpectedFailure`. |

No new Flutter package was added; the bridge is a small custom method channel plus a
headless Flutter engine.

---

## 4. Data flow

### Tapping a chip or Clear (native only)

```text
Tap "+500"
  → PendingIntent broadcast with action QUICK_ADD_CHIP and amount 500
  → QuickAddWidgetProvider.onReceive
      → QuickAddWidgetStore.read(10)
      → QuickAddWidgetState.withAddedAmount(500)  (ignored while a save is busy)
      → QuickAddWidgetStore.write(10, state)
      → QuickAddWidgetRenderer.render(...)         // shows ৳1,500
      → AppWidgetManager.updateAppWidget(10, views)
```

Tapping **Clear** follows the same path with `QuickAddWidgetState.cleared()`, setting the
amount back to `৳0`. This path never starts Flutter, so chip taps update immediately.

### Tapping `+`

```text
Tap "+"
  → QuickAddWidgetProvider.onReceive (+ goAsync)
      → QuickAddWidgetSaver.save
          → ignores empty amount; sets status=saving and busy_at=now
          → creates a headless FlutterEngine, registers plugins and a
            MethodChannel handler, executes Dart entry point quickAddWidgetMain
Dart (background isolate)
  → quickAddWidgetMain() in lib/main.dart
  → runQuickAddWidgetEntrypoint(): WidgetsFlutterBinding,
    DartPluginRegistrant.ensureInitialized(), configureDependencies()
  → QuickAddWidgetBackgroundHandler.handle()
      → getPendingRequest → {widgetId: 10, amount: 1200}
      → AddQuickEntry(amount: 1200) → AddEntry(amount, now, cash)
          → EntryRepositoryImpl → EntryLocalDataSource.insertEntry
              → one SQLite transaction: INSERT entry + INSERT sync_outbox
      → completeSave(success: true)
Native
  → SaveOperation.finish: on success resets pending amount to 0 and stores
    lastSavedAmount (status "Saved ৳1,200"); on failure keeps the pending amount
    (status "Could not save"); destroys the engine, redraws the widget, and
    finishes goAsync().
```

### Variable size

The widget is resizable both ways (`resizeMode="horizontal|vertical"`,
`minResizeWidth="110dp"`, `minResizeHeight="170dp"`).

- **Width-aware columns:** `QuickAddWidgetRenderer` reads
  `AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH`. Below 220dp (a 2-column home-screen span,
  about 168dp on Samsung) it renders `quick_add_widget_compact.xml` with two columns:
  amount + `+`, then three chip rows (`+1000/+500`, `+200/+100`, `+50/Clear`). At 220dp and
  wider it renders the 3-column `quick_add_widget.xml`. `onAppWidgetOptionsChanged`
  re-renders on every resize, so the switch is immediate. Both layouts use the same view
  IDs, so tap handling and state do not change.
- **Vertical stretch:** the header is fixed-height, and the amount row and chip rows each
  use `layout_height="0dp"` + `layout_weight="1"`. The amount field takes two of the three
  columns while `+` takes one. The grid therefore fills whatever height the user drags it
  to.

---

## 5. Edge cases handled

| Situation | Behaviour |
| --- | --- |
| `+` tapped with `৳0` | Ignored; no engine starts. |
| Repeated chip taps | Amounts add up and the display updates on each tap. |
| Amount would exceed `999,999,999` | Extra chip amount is ignored (same limit as the app's `InputLimits.maxAmount`). |
| Clear tapped | Pending amount resets to `৳0` and any status message clears. |
| Double-tap on `+` | Busy flag ignores the second tap until the first save finishes (or the timeout fires). |
| Chips or Clear tapped while saving | Ignored while the busy flag is active. |
| Save succeeds | Amount resets to `৳0`, status `Saved ৳<amount>`; the next chip/Clear tap clears the status. |
| Save fails (database or bridge error) | Pending amount kept, status `Could not save`; user can tap `+` again or adjust with chips. |
| App process dead / phone rebooted | A chip or `+` tap starts from the stored `SharedPreferences` state; missing state renders as `৳0`. |
| Save interrupted by process death | Busy flag is treated as stale after 15 seconds; the widget shows `Could not save` on refresh; next tap works. |
| Widget deleted while saving | `onDeleted` cancels the operation and destroys the engine. |
| Multiple widget instances | All state is keyed by `appWidgetId`; each widget has its own pending amount and status. |
| Save timeout | Native timeout is 8 seconds; the Dart entry point catches errors and reports failure immediately where possible. |
| Old keypad state left in prefs | Legacy `digits_<id>` keys are removed the next time the widget state is written or deleted. |

Known limitation: if Burrr is already open in the background when an entry is saved from
the widget, the visible dashboard list does not refresh until the app is reopened or the
data is reloaded. Opening the app fresh (cold start) shows the entry. The in-process
`EntryRepository.watchChanges()` stream used by the dashboard and all-entries blocs does not
change this: the widget's headless engine runs in a separate isolate with its own repository
instance and stream controller, so its notification cannot reach a running app's blocs.

---

## 6. Tests

Automated tests:

| Test file | What it proves |
| --- | --- |
| `test/features/home_widget/domain/usecases/add_quick_entry_test.dart` | Quick entries use cash, the injected clock, and pass failures through. |
| `test/features/home_widget/data/datasources/quick_add_widget_platform_data_source_test.dart` | Channel parsing, null requests, malformed payloads, and error mapping. |
| `test/features/home_widget/data/repositories/quick_add_widget_repository_impl_test.dart` | Repository success and failure mapping. |
| `test/features/home_widget/presentation/quick_add_widget_background_handler_test.dart` | Saves pending amount + reports success; reports failure; no-ops when idle. |
| `test/core/repository/base_repository_test.dart` | `WidgetBridgeException` becomes `UnexpectedFailure`. |

Native `RemoteViews` behaviour and headless engine startup cannot be exercised by
`flutter test`; they were verified manually on a connected Android 14 phone (Samsung):

- widget renders in dark theme as a 3×3 grid: header, amount field + `+`, and the two
  chip rows;
- tapped `+1000`, `+500`, `+50` → amount showed `৳1,550`;
- tapped `Clear` → amount returned to `৳0`;
- tapped `+1000`, `+200`, then `+` → status `Saved ৳1,200`, amount reset to `৳0`, the
  app never opened, and a 1200 cash entry plus its `sync_outbox` row appeared in SQLite;
- widget resizes with the launcher and keeps its state per widget id.

Manual checklist to repeat after changes:

- [ ] add widget, resize horizontally and vertically, check light and dark mode;
- [ ] tap chips to accumulate, check the max cap, tap Clear;
- [ ] save with empty/zero amount (nothing happens);
- [ ] save a combined amount and check the entry in the app and in SQLite (including outbox);
- [ ] force-stop the app, save from the widget, verify the app was not launched;
- [ ] add two widgets and check their pending amounts are independent;
- [ ] remove the widget and confirm its SharedPreferences keys are gone.

---

## 7. How to extend it later

- **Refresh open app after widget save:** add a lifecycle resume refresh to the dashboard
  and entries screens (dispatch their load events on `AppLifecycleState.resumed`), or have
  the Dart entry point emit a local broadcast that the running app listens to.
- **Payment picker / note in widget:** add more native buttons and extend the pending
  request payload; keep validation in Dart use cases.
- **Change the quick amounts:** update the chip strings/IDs in the layout, `chipViews` in
  `QuickAddWidgetRenderer`, and the `strings.xml` entries together.
- **Different defaults:** change `AddQuickEntry` (for example card instead of cash).
