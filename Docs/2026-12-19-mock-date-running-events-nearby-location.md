# 2026-12-19 — Mock-date Events, running-event region pins, Nearby location start

## High-Level Plan

**Problem.** A 2027-readiness session asked for fixes to three bugs that the 2026-09-12
validation pass recorded as open (see `Docs/2026-09-12-yap-removal-and-playa-bug-fixes.md`,
"Observations that are **not** regressions"):

1. The Events tab is empty under the "iBurn (Mock Date)" scheme, because PlayaDB's
   `notExpired`/`happeningNow` read the wall clock.
2. The map's region path never pins an event that is already running, because
   `fetchUpcomingEvents` filters on `start_time > now`.
3. Nearby says "Location unavailable" on relaunch, because nothing calls
   `startUpdatingLocation` when permission is already granted.

**Finding.** All three were already fixed on master in Phase 6 of the same 2026-09-12 doc.
That doc's "Observations" section still lists them as open, which is how they were
re-reported.

| Commit | Fix |
|---|---|
| `dff709ec` | New `PlayaDBClock.now` is the default for `notExpired`, `happeningNow`, `startingWithin`, `fetchCurrentEvents` and `fetchUpcomingEvents`. `DependencyContainer` sets it to `{ Date.present }`. New `fetchActiveEvents(startingWithin:from:)` (`end_time > now && start_time <= now + window`) feeds `UserMapViewAdapter.refreshRegionAnnotations`. Tests: `ActiveEventsAndClockTests` (PlayaDB, 3 cases). |
| `74ebad76` | `BRCAppDelegate.startLocationUpdatesIfAuthorized`, called after the manager is created and (since scenes were adopted) from `SceneDelegate.sceneDidBecomeActive`. **No tests.** |

**What this session did.** It audited the fixes for gaps and filled the test gaps:

* There are no app-side real-clock leaks on the event paths. No phone call site passes
  `Date()` to `notExpired`, `happeningNow`, `startingWithin`, `fetch*Events` or the
  occurrence status helpers. The only `notExpired()`/`happeningNow()` calls with no
  argument are inside `PlayaDBImpl.fetchEvents(filter:)`, and they take the
  `PlayaDBClock` default.
* **Fix 1, wiring test.** The clock install moved into
  `DependencyContainer.installPlayaDBClock()`, which `init` calls, so a test can check it
  without building the whole container (seeder, downloaders, WatchConnectivity).
  `iBurnTests/PlayaDBClockWiringTests.swift` mocks `Date.present` through
  `BRCMockDateEnabled`/`BRCMockDateValue`, installs the clock, and asserts that
  `PlayaDBClock.now()` returns the mocked instant and follows it when it moves.
* **Fix 2.** It is already covered by `ActiveEventsAndClockTests`. A running event is
  included and an ended one is excluded, and `fetchUpcomingEvents` still excludes running
  events. Nothing was added.
* **Fix 3, new tests.** `iBurnTests/LocationStartOnLaunchTests.swift` uses a
  `CLLocationManager` subclass stub that overrides `authorizationStatus` and records
  `startUpdatingLocation`. It sets the stub on a fresh `BRCAppDelegate()` (not the test
  host's shared delegate) and asserts that updates start for `.authorizedWhenInUse` and
  `.authorizedAlways`, and never for `.notDetermined`, `.denied` or `.restricted`.

## Technical Details

### `iBurn/DependencyContainer.swift`

```swift
    /// Points every "not expired" / "happening now" query in PlayaDB at the app's mockable
    /// `Date.present`, so the Mock Date scheme moves the Events tab and map with it.
    static func installPlayaDBClock() {
        PlayaDBClock.now = { Date.present }
    }
    ...
        Self.installPlayaDBClock()   // was: PlayaDBClock.now = { Date.present }
```

### New test files (`iBurnTests` is a synced group, so no pbxproj edits)

* `iBurnTests/PlayaDBClockWiringTests.swift`: `testInstalledClockFollowsMockedPresent`.
  `tearDown` clears the mock-date defaults and reinstalls the clock.
* `iBurnTests/LocationStartOnLaunchTests.swift`: `testStartsWhenAuthorizedWhenInUse`,
  `testStartsWhenAuthorizedAlways`, `testDoesNotStartWithoutPermission`.

### Worktree setup notes

* Submodules were unpopulated. They were populated from the main checkout's clones by
  pointing `submodule.Submodules/<name>.url` at
  `/Users/chrisbal/Documents/Code/iBurn-iOS/Submodules/<name>` and running
  `git -c protocol.file.allow=always submodule update --init`. The first
  `swift test --package-path Packages/PlayaDB` failed only because
  `Submodules/iBurn-Data/Package.swift` was missing.
* The gitignored `BRCSecrets.m`, `InfoPlistSecrets.h` and `GoogleService-Info.plist` were
  copied from the main checkout. They are not committed.

## Results

* `swift test --package-path Packages/PlayaDB`: **375 passed**, 0 failed.
* `xcodebuild test -scheme iBurnTests`: **succeeded** (full suite, 0 failures). The
  `-only-testing` run of the two new classes executed 4 tests with 0 failures.
* The first iBurnTests attempt failed to compile. `DependencyContainer` is `@MainActor`, so
  `PlayaDBClockWiringTests` became `@MainActor` with an `async throws` `tearDown`.
* **Destination drift.** This machine now has only the iOS 27.3 simulator runtime; the
  27.0 runtime is "Unavailable". The CLAUDE.md destination
  `name=iPhone 18 Pro Max,OS=27.0` fails with "Unable to find a device matching the
  provided destination specifier", so the run used the iPhone 18 Pro Max (27.3) simulator
  by its id. CI pins 27.0 on its own image, so it is unaffected.
* Not done: the optional drive-app pass. The tests cover the logic; behaviour on the
  simulator was not re-checked this session.

## Follow-ups

* `.claude/skills/drive-app/references/flows.md` is stale on both points:
  * §3 still says mock-date day tabs read "No events found" until "Show Expired Events" is
    on.
  * The note near line 863 still describes Nearby "Location unavailable" on relaunch.
  The sandbox in this session denies writes under `.claude/skills`, so it was not updated
  here.
* The "Observations" section of `Docs/2026-09-12-yap-removal-and-playa-bug-fixes.md` still
  reads as open. Phase 6 of the same doc closes all three items.
* iBurnWatch uses the wall clock in `WatchEmbargo.canShowLocations(now: Date = Date())`,
  `DetailScreen` (`let now = Date()`) and `EventListScreen` (`startOfDay(for: Date())`).
  The watch has no mock-date path at all. This only matters if mock-date driving of the
  watch is wanted.

## Cross-References

* `Docs/2026-09-12-yap-removal-and-playa-bug-fixes.md`: original observations (Phase 5)
  and the fixes (Phase 6).
* `Packages/PlayaDB/Tests/PlayaDBTests/ActiveEventsAndClockTests.swift`
* `iBurn/BRCAppDelegate.m` `startLocationUpdatesIfAuthorized`, `iBurn/SceneDelegate.swift`
  `sceneDidBecomeActive`.

## Expected Outcomes

* The Mock Date scheme's Events tab shows festival-week events without "Show Expired
  Events".
* The region map pins events that are already in progress.
* Nearby has a location on relaunch when permission was granted earlier.
* Regressions in the clock wiring or the launch-time location start now fail unit tests.
