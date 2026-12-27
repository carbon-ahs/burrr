# Handoff: Synchronizing Dashboard and All Entries with a Shared Repository Stream

> **Purpose:** Give a future coding agent enough context to continue the implementation, and provide the developer with a teaching note explaining the problem, the architectural decision, and the remaining work.
>
> **Status (updated):** Implemented and covered by automated tests. Both page blocs subscribe through `WatchEntryChanges` and reload on repository change notifications; the duplicate page-local reloads were removed; repository, use-case, bloc, and view tests were updated. The manual device checklist in §10 is still for the owner to run.
>
> **Project context:** Flutter app using `flutter_bloc`, Clean Architecture, GetIt, a local database, and GoRouter with `StatefulShellRoute.indexedStack`.

---

## 1. Problem being solved

The app has two screens that display income/expense entries:

- **Dashboard**: weekly income/expense summary plus the latest three entries.
- **All Entries**: all active entries, with kind and date-range filters.

The observed behaviour was:

1. A newly added entry did not appear in All Entries.
2. Editing/deleting an entry from Dashboard did not update All Entries.
3. Editing/deleting an entry from All Entries did not update Dashboard.
4. Force-closing and reopening the app showed the correct data.

The database writes were succeeding. The issue was stale in-memory BLoC state.

## 2. Root cause

The app uses a `StatefulShellRoute.indexedStack`:

```dart
// Abridged: the real router also includes the Settings branch and its
// expense-categories sub-route.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.dashboard,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShellPage(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.dashboard,
              builder: (context, state) => const DashboardPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.entries,
              builder: (context, state) => const AllEntriesPage(),
            ),
          ],
        ),
      ],
    ),
  ],
);
```

`StatefulShellRoute.indexedStack` retains the navigation branches and their widget state when switching branches. The app's feature-scoped BLoCs therefore remain alive when the user switches between Dashboard and All Entries. Returning to a branch does not necessarily recreate its BLoC or rerun its initial load.

Each BLoC originally refreshed only when its own page requested it:

- `DashboardBloc` handled `DashboardDataRequested`.
- `AllEntriesBloc` handled `AllEntriesDataRequested`.

The entry form wrote to the database, but the other page's BLoC received no signal that its cached state had become stale.

Restarting the app appeared to fix the problem because fresh BLoCs fetched the latest database contents.

## 3. Existing architecture to preserve

The app follows a feature-scoped BLoC approach:

- `DashboardPage` creates/provides `DashboardBloc`.
- `AllEntriesPage` creates/provides `AllEntriesBloc` and requests the initial load.
- `EntryFormSheet` creates/provides `EntryFormBloc` for the add/edit/delete form.
- Use cases depend on the `EntryRepository` abstraction.
- GetIt provides dependencies.

The All Entries page pattern before the change was:

```dart
class AllEntriesPage extends StatelessWidget {
  const AllEntriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AllEntriesBloc>(
      create: (_) => AllEntriesBloc(
        getAllEntries: getIt<GetAllEntries>(),
        filterEntries: getIt<FilterEntries>(),
      )..add(const AllEntriesDataRequested()),
      child: const AllEntriesView(),
    );
  }
}
```

It now also receives `watchEntryChanges: getIt<WatchEntryChanges>()` (see §7.2).

**Do not solve this by moving both page BLoCs into a global provider or by making one BLoC depend directly on the other.** The selected design keeps each BLoC responsible for its own state and uses a shared repository-level notification stream to tell interested BLoCs when entry data changes.

## 4. Entry form and bottom-sheet flow already in place

The form BLoC performs the write operation and emits a success result:

- `EntryFormResult.saved`
- `EntryFormResult.updated`
- `EntryFormResult.deleted`

The form view already listens for success and closes the sheet while returning the result:

```dart
listener: (context, state) {
  Navigator.of(context).pop(state.result);
},
```

The sheet helper returns that result to its caller:

```dart
Future<EntryFormResult?> showEntryFormSheet(
  BuildContext context, {
  MoneyEntry? entry,
}) async {
  final defaultKind = entry == null
      ? await _readDefaultKind()
      : EntryKind.expense;

  if (!context.mounted) return null;

  return showModalBottomSheet<EntryFormResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => EntryFormSheet(
      entry: entry,
      defaultKind: defaultKind,
    ),
  );
}
```

Both page-level `_openEntryForm()` methods originally awaited the sheet and refreshed only the BLoC belonging to the calling page. The snippets below show that earlier behavior for reference; the manual `bloc.add(...)` refresh lines were removed once both blocs subscribed to the shared stream.

Dashboard:

```dart
Future<void> _openEntryForm(
  BuildContext context, {
  MoneyEntry? entry,
}) async {
  final bloc = context.read<DashboardBloc>();
  final result = await showEntryFormSheet(context, entry: entry);
  if (result == null || !context.mounted) return;

  bloc.add(const DashboardDataRequested());

  final message = switch (result) {
    EntryFormResult.saved => AppStrings.entrySaved,
    EntryFormResult.updated => AppStrings.entryUpdated,
    EntryFormResult.deleted => AppStrings.entryDeleted,
  };

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}
```

All Entries:

```dart
Future<void> _openEntryForm(
  BuildContext context,
  MoneyEntry entry,
) async {
  final bloc = context.read<AllEntriesBloc>();
  final result = await showEntryFormSheet(context, entry: entry);
  if (result == null || !context.mounted) return;

  bloc.add(const AllEntriesDataRequested());

  final message = switch (result) {
    EntryFormResult.saved => AppStrings.entrySaved,
    EntryFormResult.updated => AppStrings.entryUpdated,
    EntryFormResult.deleted => AppStrings.entryDeleted,
  };

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}
```

These methods were valid for local refresh but did not notify the inactive, retained branch. Both BLoCs now subscribe to the shared stream, so the manual `bloc.add(...)` refresh lines have been removed from both views to avoid duplicate reloads. Result handling, the mounted check, and the SnackBars remain.

## 5. Chosen solution: repository change-notification stream

A broadcast stream is owned by the singleton `EntryRepositoryImpl`.

When an entry is successfully added, updated, or deleted, the repository emits a notification. Both BLoCs subscribe to the same stream and dispatch their own existing data-request event.

Conceptually:

```text
Add / Update / Delete
        |
        v
EntryRepositoryImpl
  writes to local data source
  emits change notification after success
        |
        v
shared broadcast stream
        |
        +---------------------------+
        |                           |
        v                           v
DashboardBloc                 AllEntriesBloc
DashboardDataRequested        AllEntriesDataRequested
        |                           |
        v                           v
reload summary + recent        reload all entries
                                and reapply current filters
```

The stream carries no entry payload (`void`). It is an invalidation signal: each BLoC uses its existing use cases to fetch the authoritative current data.

### Why a broadcast stream?

A regular single-subscription stream cannot serve both BLoCs as independent listeners. `StreamController<void>.broadcast()` allows Dashboard and All Entries to subscribe at the same time.

### Why emit after the database write?

A notification must only be sent after the write succeeds. If the local data source throws, `BaseRepository.execute` handles the failure and the notification line is never reached.

### Why use the repository?

The repository is the shared boundary used by the entry write use cases. It already represents the source through which entry changes are persisted, and it is independent of either screen. This avoids direct DashboardBloc-to-AllEntriesBloc or AllEntriesBloc-to-DashboardBloc dependencies.

## 6. Work completed or reported as completed

The following work was shown in the conversation:

### 6.1 Repository contract

The `EntryRepository` contract was extended with:

```dart
Stream<void> watchChanges();
```

The rest of the interface includes `add`, `update`, `delete`, `getAll`, `getRecent`, and `getInRange`.

### 6.2 Repository implementation

The user supplied this updated write-side implementation:

```dart
class EntryRepositoryImpl extends BaseRepository implements EntryRepository {
  EntryRepositoryImpl(this._localDataSource);

  final EntryLocalDataSource _localDataSource;

  final StreamController<void> _changesController =
      StreamController<void>.broadcast();

  @override
  Stream<void> watchChanges() => _changesController.stream;

  @override
  Future<Either<Failure, Unit>> add(MoneyEntry entry) {
    return execute(() async {
      await _localDataSource.insertEntry(entry);
      _changesController.add(null);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> update(MoneyEntry entry) {
    return execute(() async {
      await _localDataSource.updateEntry(entry);
      _changesController.add(null);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> delete({
    required String id,
    required DateTime deletedAt,
  }) {
    return execute(() async {
      await _localDataSource.deleteEntry(id: id, deletedAt: deletedAt);
      _changesController.add(null);
      return unit;
    });
  }
}
```

The user's pasted implementation was focused on the changed methods; the existing read methods (`getAll`, `getRecent`, `getInRange`) should remain in the complete class.

Ensure `dart:async` is imported for `StreamController`.

### 6.3 GetIt lifecycle

The user's registrations show that `EntryRepository` is a lazy singleton and all relevant use cases resolve that same instance:

```dart
getIt.registerLazySingleton<EntryRepository>(
  () => EntryRepositoryImpl(getIt<EntryLocalDataSource>()),
);

getIt.registerLazySingleton<AddEntry>(
  () => AddEntry(getIt<EntryRepository>()),
);

getIt.registerLazySingleton<UpdateEntry>(
  () => UpdateEntry(getIt<EntryRepository>()),
);

getIt.registerLazySingleton<DeleteEntry>(
  () => DeleteEntry(getIt<EntryRepository>()),
);

getIt.registerLazySingleton<GetRecentEntries>(
  () => GetRecentEntries(getIt<EntryRepository>()),
);

getIt.registerLazySingleton<GetAllEntries>(
  () => GetAllEntries(getIt<EntryRepository>()),
);

getIt.registerLazySingleton<GetLastSevenDaysSummary>(
  () => GetLastSevenDaysSummary(getIt<EntryRepository>()),
);
```

This is an important part of the solution: the listeners and write use cases must share the same repository instance and therefore the same controller.

### 6.4 WatchEntryChanges use case

The agreed use-case implementation is:

```dart
/// Watches for changes to income and expense entries.
class WatchEntryChanges {
  const WatchEntryChanges(this._repository);

  final EntryRepository _repository;

  Stream<void> call() {
    return _repository.watchChanges();
  }
}
```

The GetIt registration is:

```dart
getIt.registerLazySingleton<WatchEntryChanges>(
  () => WatchEntryChanges(getIt<EntryRepository>()),
);
```

Verified in `lib/features/entries/domain/usecases/watch_entry_changes.dart` and `lib/core/di/injection.dart`; it resolves the same singleton `EntryRepository` used by the write use cases.

### 6.5 DashboardBloc subscription

The user reported **“done”** after being instructed to:

- Add `WatchEntryChanges` as a constructor dependency.
- Store it in a field.
- Subscribe in the DashboardBloc constructor.
- Dispatch `DashboardDataRequested` whenever a notification arrives.
- Cancel the subscription in `close()`.
- Pass `getIt<WatchEntryChanges>()` when constructing `DashboardBloc` in `DashboardPage`.

The intended pattern is:

```dart
import 'dart:async';

// In DashboardBloc:
final WatchEntryChanges _watchEntryChanges;
StreamSubscription<void>? _entryChangesSubscription;

// In the constructor body, after registering the event handler:
_entryChangesSubscription = _watchEntryChanges().listen((_) {
  add(const DashboardDataRequested());
});

// In DashboardPage's DashboardBloc constructor:
watchEntryChanges: getIt<WatchEntryChanges>(),

// In DashboardBloc:
@override
Future<void> close() async {
  await _entryChangesSubscription?.cancel();
  await super.close();
}
```

Verified in `lib/features/dashboard/presentation/bloc/dashboard_bloc.dart` and `lib/features/dashboard/presentation/pages/dashboard_page.dart`; the implementation matches this intended pattern.

## 7. Implementation work (completed)

### 7.1 AllEntriesBloc subscription

Completed: `AllEntriesBloc` accepts `WatchEntryChanges`, stores it, subscribes in the constructor, dispatches `AllEntriesDataRequested` on notifications, and cancels the subscription in `close()`.

The original `AllEntriesBloc` had these dependencies and event handlers:

```dart
class AllEntriesBloc extends Bloc<AllEntriesEvent, AllEntriesState> {
  AllEntriesBloc({
    required GetAllEntries getAllEntries,
    required FilterEntries filterEntries,
  }) : _getAllEntries = getAllEntries,
       _filterEntries = filterEntries,
       super(const AllEntriesState()) {
    on<AllEntriesDataRequested>(_onDataRequested);
    on<AllEntriesKindFilterChanged>(_onKindFilterChanged);
    on<AllEntriesDateRangeFilterChanged>(_onDateRangeFilterChanged);
    on<AllEntriesFiltersCleared>(_onFiltersCleared);
  }

  final GetAllEntries _getAllEntries;
  final FilterEntries _filterEntries;

  List<MoneyEntry> _allEntries = const [];

  // Existing handlers continue unchanged.
}
```

It was updated to accept `WatchEntryChanges` and subscribe in the constructor:

```dart
import 'dart:async';

class AllEntriesBloc extends Bloc<AllEntriesEvent, AllEntriesState> {
  AllEntriesBloc({
    required GetAllEntries getAllEntries,
    required FilterEntries filterEntries,
    required WatchEntryChanges watchEntryChanges,
  }) : _getAllEntries = getAllEntries,
       _filterEntries = filterEntries,
       _watchEntryChanges = watchEntryChanges,
       super(const AllEntriesState()) {
    on<AllEntriesDataRequested>(_onDataRequested);
    on<AllEntriesKindFilterChanged>(_onKindFilterChanged);
    on<AllEntriesDateRangeFilterChanged>(_onDateRangeFilterChanged);
    on<AllEntriesFiltersCleared>(_onFiltersCleared);

    _entryChangesSubscription = _watchEntryChanges().listen((_) {
      add(const AllEntriesDataRequested());
    });
  }

  final GetAllEntries _getAllEntries;
  final FilterEntries _filterEntries;
  final WatchEntryChanges _watchEntryChanges;

  StreamSubscription<void>? _entryChangesSubscription;

  // Keep existing handlers and _allEntries logic unchanged.

  @override
  Future<void> close() async {
    await _entryChangesSubscription?.cancel();
    await super.close();
  }
}
```

The existing filter logic was left unchanged.

### 7.2 AllEntriesPage GetIt construction

Completed — the page passes the new dependency:

```dart
return BlocProvider<AllEntriesBloc>(
  create: (_) => AllEntriesBloc(
    getAllEntries: getIt<GetAllEntries>(),
    filterEntries: getIt<FilterEntries>(),
    watchEntryChanges: getIt<WatchEntryChanges>(),
  )..add(const AllEntriesDataRequested()),
  child: const AllEntriesView(),
);
```

The initial `AllEntriesDataRequested` is kept. The stream is a broadcast stream with no replay; it only sends future notifications, so initial page loading is still required.

### 7.3 Remove redundant manual refreshes

Completed: the page-local refresh dispatches were removed from both `_openEntryForm()` methods (shown here as the removed lines):

```dart
bloc.add(const DashboardDataRequested());
```

and:

```dart
bloc.add(const AllEntriesDataRequested());
```

Kept:

- `await showEntryFormSheet(...)`
- the mounted/result null checks
- the success-message switch
- the SnackBar

The repository stream notifies both BLoCs, including the one not involved in opening the form. The initial load events in `DashboardPage` and `AllEntriesPage` remain in place.

## 8. Why the All Entries filters should survive a refresh

The existing `AllEntriesBloc._onDataRequested` stores the newly fetched entries and applies the current filter:

```dart
_allEntries = entries;

emit(
  state.copyWith(
    status: AllEntriesStatus.success,
    entries: _filtered(entries, state.filter),
    failure: null,
  ),
);
```

The current filter is `state.filter`, so an entry-change notification reloads the underlying entries and then reapplies the currently selected filter. The filter-selection events and `_applyFilter` implementation remain unchanged.

## 9. Lifecycle and correctness notes

1. **One shared repository instance is essential.** The GetIt `EntryRepository` registration is a lazy singleton. Keep it that way unless there is a deliberate architectural reason to change it.
2. **The stream is broadcast.** DashboardBloc and AllEntriesBloc each have their own subscription.
3. **Each BLoC owns its subscription, not the controller.** When a page BLoC closes, cancel only that BLoC's `StreamSubscription`. Do not close the repository's controller from either BLoC.
4. **The repository owns the controller.** Since it is an app-lifetime singleton, its controller normally lives for the app process lifetime. If the app has an explicit repository/application shutdown lifecycle, close it there—not when an individual page is disposed.
5. **The stream has no replay.** A BLoC created after a change will not receive past notifications. Its normal initial `DataRequested` event must remain.
6. **Duplicate refresh risk.** While both the stream subscription and the old page-level manual refresh calls were active, the initiating page could fetch twice. The manual refresh dispatches were removed after both subscribers were in place.
7. **Do not directly connect the BLoCs to each other.** They should independently observe the repository-level signal.
8. **Avoid unawaited stream-subscription leaks.** Verify each BLoC cancels its own subscription in `close()`.
9. **Check the write paths.** This stream emits only when writes pass through `EntryRepositoryImpl.add/update/delete` in the same isolate. A background sync pull or direct local data source call would bypass it. The quick-add home screen widget does go through `AddEntry → EntryRepositoryImpl`, but it runs in a headless background isolate with its own GetIt graph and therefore its own repository/controller, so its writes still do not notify a running app's page blocs. That known limitation is documented in `docs/features/quick-add-widget.md`; a future lifecycle-resume refresh or a cross-isolate signal would be needed. Also note that renaming an expense category does not emit an entry change notification, even though the dashboard's recent rows display the joined category name.
10. **Check mutation atomicity and sync outbox behaviour.** Existing repository methods call the local data source, which is responsible for the actual entry write and outbox recording. Keep the notification after the full operation has succeeded; do not move it before the awaited write.

## 10. Verification and test plan

After completing the AllEntriesBloc subscription and removing duplicate manual refresh calls, run formatting, static analysis, and tests using the project's normal commands. At minimum, verify these scenarios on a running app:

| Action | Where performed | Expected result |
|---|---|---|
| Add entry | Dashboard | Dashboard and All Entries show the new entry/data |
| Edit entry | Dashboard | Dashboard and All Entries show updated values |
| Delete entry | Dashboard | Entry disappears from All Entries; summary/recent data refresh |
| Add entry | All Entries, if add is supported there | Dashboard and All Entries refresh |
| Edit entry | All Entries | Dashboard and All Entries show updated values |
| Delete entry | All Entries | Dashboard and All Entries refresh |
| Apply a kind filter, then edit/delete | All Entries | Filter selection remains; results reflect current data |
| Apply a date-range filter, then edit/delete | All Entries | Date-range selection remains; results reflect current data |
| Switch branches repeatedly | Both | No stale data and no subscription exceptions |
| Cancel/dismiss the entry form | Either | No data refresh and no success SnackBar |
| Force a write failure | Either | No change notification and no false refresh |

Automated tests added:

- `test/features/entries/data/repositories/entry_repository_impl_test.dart` — `watchChanges()` supports multiple listeners; successful `add`, `update`, and `delete` each emit one notification; the notification waits for the write to finish; a failed write emits nothing.
- `test/features/entries/domain/usecases/watch_entry_changes_test.dart` — forwards the repository change stream.
- `test/features/dashboard/presentation/bloc/dashboard_bloc_test.dart` — a repository change triggers a reload; closing the bloc cancels its subscription (using `blocTest` + `mocktail` with a broadcast `StreamController`).
- `test/features/entries/presentation/bloc/all_entries_bloc_test.dart` — a repository change reloads and keeps the active filter; closing cancels the subscription.
- `test/features/dashboard/presentation/views/dashboard_view_test.dart` and `test/features/entries/presentation/views/all_entries_view_test.dart` — update/delete show snackbars without manually dispatching a data-request event.

All automated tests pass and `fvm flutter analyze` is clean. The manual device matrix above has not been run in this pass.

## 11. Teaching notes: concepts to understand

### State is not the database

The database is persisted state. Each BLoC's `state` is an in-memory snapshot. A successful database write does not mutate objects already held by other BLoCs. Each affected BLoC must be told to fetch fresh data or receive a deliberate state update.

### A feature-scoped BLoC can outlive a visible screen

A BLoC provided inside a page is scoped to that page's widget subtree, but a stateful router can retain that page subtree while another branch is visible. “Not currently visible” does not mean “disposed.”

### Broadcast stream as invalidation, not data transport

This stream does not send the new `MoneyEntry`. It announces that the shared entry data may have changed. Each subscriber reloads through its own use cases. This keeps the Dashboard and All Entries responsibilities separate.

### Repository as a shared boundary

The repository is already the abstraction through which the app reads and writes entry data. It is a suitable place to expose a change signal to multiple consumers without introducing dependencies between presentation-layer BLoCs.

### Subscription lifecycle

A `StreamSubscription` is a resource. The BLoC that creates it must cancel it in `close()`. The stream controller has a different owner—the singleton repository—so a page BLoC must not close the shared controller.

## 12. Follow-up notes

The implementation steps from the original handoff are complete:

1. `EntryRepository.watchChanges()` and the notification placement in `EntryRepositoryImpl` are verified.
2. `WatchEntryChanges` and its GetIt registration exist and share the singleton `EntryRepository`.
3. `DashboardBloc` / `DashboardPage` wiring is verified.
4. `AllEntriesBloc` subscribes and cancels its subscription in `close()`.
5. `AllEntriesPage` passes `WatchEntryChanges` and keeps its initial `AllEntriesDataRequested`.
6. The duplicate page-local refresh dispatches were removed from both views while preserving result handling and SnackBars.
7. Formatter, analyzer, and all automated tests were run; the manual device matrix in §10 is still for the owner to run.
8. Other entry-writing paths were reviewed: the quick-add widget writes through the repository but in a separate background isolate, so it remains outside this in-process stream (see `docs/features/quick-add-widget.md`).

**Important collaboration preference:** The developer prefers step-by-step teaching, wants to understand the reason for each change, and does not want large unreviewed code dumps. Explain the next small change, ask for or inspect the relevant existing code, and avoid rewriting unrelated parts. The developer prefers KISS and architecture that can be clearly justified in code review.

---

## Current status summary

| Item | Status |
|---|---|
| Root cause identified: retained `StatefulShellRoute.indexedStack` branches | Confirmed from router code |
| Shared `EntryRepository` lazy singleton | Confirmed |
| `EntryRepository.watchChanges()` contract | Implemented |
| Broadcast controller and notifications after add/update/delete | Implemented and tested |
| `WatchEntryChanges` use case and GetIt registration | Implemented and tested |
| DashboardBloc subscription and wiring | Implemented and tested |
| AllEntriesBloc subscription and wiring | Implemented and tested |
| Remove duplicate manual page refresh dispatches | Done; view tests updated |
| Automated tests | Added/updated; `fvm flutter analyze` clean, `fvm flutter test` green |
| Manual device verification | **Pending (owner)** |
| Other entry-writing paths reviewed | Reviewed; quick-add widget isolated background write remains a documented limitation |

The in-app synchronization fix is implemented and verified by automated tests. Manual testing on a device (including both retained branches) is the remaining verification step.
