# Feature walkthrough: quick-add home screen widget

Status: implemented (Android only). A small home screen widget for adding an income entry
without opening Burrr.

---

## 1. What the user sees

The widget is a compact card with:

- **AMOUNT (৳)** label and an amount field showing the typed whole-Taka amount (or `0`);
- a teal **+** button beside the amount field;
- an in-widget number pad: `1`–`9`, `0`, `00`, and backspace (`⌫`);
- a small status message in the header: `Saving…`, then `Saved` or `Could not save`.

How it behaves:

1. Add it from the launcher's widget picker: long-press the home screen → **Widgets** →
   **Burrr quick add** (the picker preview shows the real layout).
2. Tap digits to type an amount; backspace removes the last digit; `00` appends two zeros.
3. Tap **+**. The status shows `Saving…`. On success the amount clears and the widget
   shows `Saved`. On failure the typed amount stays and the widget shows `Could not save`,
   so the user can simply tap **+** again.
4. **Burrr never opens** from the widget. Saving happens in the background through the
   same database and `AddEntry` use case as the in-app form.

Widget entries are saved with payment mode **cash**, the **current time**, and **no note**.

Android does not allow real text boxes or the system keyboard inside a home screen widget,
so the amount field is a styled read-only display and the number pad is made of widget
buttons. That is why the widget uses a keypad instead of an `EditText`.

---

## 2. Adding the widget to a phone

1. Install the app (`fvm flutter run` or install a built APK) and open it once if needed.
2. Long-press an empty area of the home screen, tap **Widgets**, find **Burrr** or
   **Burrr quick add**, and add it.
3. The widget may be resized; the keys share the available height.

The widget works in light and dark system themes.

---

## 3. The pieces and where they live

### Android native (widget UI and bridge)

| File | Role |
| --- | --- |
| `android/app/src/main/res/layout/quick_add_widget.xml` | `RemoteViews` layout: amount field, `+`, and the 12 keypad keys. |
| `android/app/src/main/res/xml/quick_add_widget_info.xml` | Provider metadata (size, resize mode, preview layout on Android 12+ via `xml-v31`). |
| `android/app/src/main/res/drawable/widget_*.xml` | Rounded backgrounds/ripples for the card, field, keys, and `+` button. |
| `android/app/src/main/res/values/colors.xml`, `values-night/colors.xml` | Light and dark widget colours. |
| `android/app/src/main/res/values/strings.xml` | Every label, description, and status shown by the widget. |
| `kotlin/.../quickaddwidget/QuickAddWidgetState.kt` | Digit-buffer rules (nine digits max, no leading zero, backspace, `00`) and status enum. |
| `kotlin/.../quickaddwidget/QuickAddWidgetStore.kt` | Per-widget state in `SharedPreferences` (`digits_<id>`, `status_<id>`, `busy_at_<id>`). |
| `kotlin/.../quickaddwidget/QuickAddWidgetRenderer.kt` | Builds `RemoteViews` and attaches broadcast `PendingIntent`s for every key. |
| `kotlin/.../quickaddwidget/QuickAddWidgetSaver.kt` | Starts a short-lived headless `FlutterEngine` for a `+` tap and finishes the save. |
| `kotlin/.../quickaddwidget/QuickAddWidgetProvider.kt` | `AppWidgetProvider`: lifecycle callbacks, native digit/backspace handling, and routing the `+` tap. |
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

### Tapping a digit, `00`, or backspace (native only)

```text
Tap "5"
  → PendingIntent broadcast with action QUICK_ADD_DIGIT and widget id 10
  → QuickAddWidgetProvider.onReceive
      → QuickAddWidgetStore.read(10)
      → QuickAddWidgetState.appendDigit(5)      (rejected while a save is busy)
      → QuickAddWidgetStore.write(10, state)
      → QuickAddWidgetRenderer.render(...)
      → AppWidgetManager.updateAppWidget(10, views)
```

This path never starts Flutter, so key presses update immediately.

### Tapping `+`

```text
Tap "+"
  → QuickAddWidgetProvider.onReceive (+ goAsync)
      → QuickAddWidgetSaver.save
          → state becomes status=saving, busy_at=now; widget shows "Saving…"
          → creates a headless FlutterEngine, registers plugins and a
            MethodChannel handler, executes Dart entry point quickAddWidgetMain
Dart (background isolate)
  → quickAddWidgetMain() in lib/main.dart
  → runQuickAddWidgetEntrypoint(): WidgetsFlutterBinding,
    DartPluginRegistrant.ensureInitialized(), configureDependencies()
  → QuickAddWidgetBackgroundHandler.handle()
      → getPendingRequest → {widgetId: 10, amount: 5555}
      → AddQuickEntry(amount: 5555) → AddEntry(amount, now, cash)
          → EntryRepositoryImpl → EntryLocalDataSource.insertEntry
              → one SQLite transaction: INSERT entry + INSERT sync_outbox
      → completeSave(success: true)
Native
  → SaveOperation.finish: clears digits on success (keeps them on failure),
    clears busy flag, destroys the engine, redraws the widget with
    "Saved" or "Could not save", and finishes goAsync().
```

The full save took about 1.5 seconds on a cold app process on the test phone.

---

## 5. Edge cases handled

| Situation | Behaviour |
| --- | --- |
| `+` tapped with empty or zero amount | Ignored; no engine starts. |
| More than 9 digits | Extra digits are ignored (`999,999,999` is the app's max amount). |
| Leading zero | Ignored; the first digit must be non-zero. |
| Double-tap on `+` | Busy flag ignores the second tap until the first save finishes (or the timeout fires). |
| Digits tapped while saving | Ignored while the busy flag is active. |
| Save succeeds | Digits cleared, status `Saved`; the next digit (or save) clears the status. |
| Save fails (database or bridge error) | Digits kept, status `Could not save`; user can tap `+` again. |
| App process dead / phone rebooted | A `+` tap starts the headless engine on demand; missing widget state renders as an empty amount. |
| Save interrupted by process death | Busy flag is treated as stale after 15 seconds; the widget shows `Could not save` on refresh; next tap works. |
| Widget deleted while saving | `onDeleted` cancels the operation and destroys the engine. |
| Multiple widget instances | All state is keyed by `appWidgetId`; each widget has its own amount and status. |
| Save timeout | Native timeout is 8 seconds; the Dart entry point catches errors and reports failure immediately where possible. |
| Screenshot/security | All widget actions are broadcasts to an `android:exported="false"` receiver; no Activity is launched. |

Known limitation: if Burrr is already open in the background when an entry is saved from
the widget, the visible dashboard list does not refresh until the app is reopened or the
data is reloaded. Opening the app fresh (cold start) shows the entry.

---

## 6. Tests

Automated tests added:

| Test file | What it proves |
| --- | --- |
| `test/features/home_widget/domain/usecases/add_quick_entry_test.dart` | Quick entries use cash, the injected clock, and pass failures through. |
| `test/features/home_widget/data/datasources/quick_add_widget_platform_data_source_test.dart` | Channel parsing, null requests, malformed payloads, and error mapping. |
| `test/features/home_widget/data/repositories/quick_add_widget_repository_impl_test.dart` | Repository success and failure mapping. |
| `test/features/home_widget/presentation/quick_add_widget_background_handler_test.dart` | Saves pending amount + reports success; reports failure; no-ops when idle. |
| `test/core/repository/base_repository_test.dart` | `WidgetBridgeException` becomes `UnexpectedFailure`. |

Native `RemoteViews` behaviour and headless engine startup cannot be exercised by
`flutter test`; they were verified manually on a connected Android 14 phone (Samsung):

- added the widget from the launcher widget picker; layout renders in dark theme;
- typed digits / `00` / backspace and saw the amount update;
- with the app process dead, tapped `+` for `5555`: status went `Saving…` → `Saved`,
  amount cleared, the app did not open, and the entry appeared in `entries` plus its
  `sync_outbox` row in the SQLite database;
- confirmed the widget's status and amount persist per widget id.

Manual checklist to repeat after changes:

- [ ] add widget, resize it, check light and dark mode;
- [ ] type, backspace, `00`, max 9 digits, empty/zero `+`;
- [ ] save and check the entry in the app and in SQLite (including outbox);
- [ ] force-stop the app, save from the widget, verify the app was not launched;
- [ ] add two widgets and check their states are independent;
- [ ] remove the widget and confirm its SharedPreferences keys are gone.

---

## 7. How to extend it later

- **Refresh open app after widget save:** add a lifecycle resume refresh to the dashboard
  and entries screens (dispatch their load events on `AppLifecycleState.resumed`), or have
  the Dart entry point emit a local broadcast that the running app listens to.
- **Payment picker / note in widget:** add more native buttons and extend the pending
  request payload; keep validation in Dart use cases.
- **Monthly total on the widget:** add a use case to compute totals and have the widget
  render them; the existing plan discussion is in `docs/plans/home-screen-widget.md`.
- **Different defaults:** change `AddQuickEntry` (for example card instead of cash).
