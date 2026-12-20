# 2026-12-19 — Year rollover audit (2026 → 2027 prep)

## High-Level Plan

**Problem.** Each season, rolling iBurn to a new year has meant hunting down hard-coded years
scattered across the app, the watch, the seed tool, the data submodule, the website and App Store
metadata. Missed ones don't fail the build. They ship last year's state: embargo latches that carry
over, seeds that aren't found, the geocoder on last year's streets, a stale TestFlight title
(issue #182).

**Solution.**
1. Inventory every hard-coded year in app/package source (not tests/data).
2. Where it's cheap and safe, derive the year from `iBurn/YearSettings.plist` (`PlayaYear`).
3. Add guard tests that fail a half-finished rollover.
4. Write a "Year Rollover Checklist" (section 1 of `Docs/RELEASE_CHECKLIST.md`) for everything
   that still has to be edited by hand.

The year itself is **not** changed; 2027 data doesn't exist yet.

## Inventory (before this change)

| Location | What | Disposition |
|---|---|---|
| `iBurn/YearSettings.plist` | `PlayaYear`, dates, Man centre | **The single source** (manual each year) |
| `iBurn/Bundle+iBurn.swift` | `import iBurn2026*`, `iBurn2026Map.year` for cache dir | Imports kept (module names are year-named), funnelled through `CurrentAPIData`/`CurrentMap`/`CurrentMediaFiles` typealiases; cache dir now uses `YearSettings.playaYear` |
| `iBurn/NSUserDefaults+iBurn.m` | `kBRCEntered2026EmbargoPasscodeKey`, `…BurningManRegionKey` | Derived: `kBRCEntered<YearSettings.playaYear>…` (identical strings for 2026, so no migration) |
| `iBurnWatch/WatchEmbargo.swift` | `embargoUnlockedFromPhone`, `embargoRegionSeen` — **not year-scoped at all** | Now `…-<PlayaYear>`. Without this, a watch unlocked by the 2026 phone would show 2027 placement pre-embargo |
| `iBurnWatch/WatchSeeder.swift` | `PlayaDB-\(iBurn2026APIData.year).zip`; `iBurn2026APIData.bundle` | Zip name from `PlayaYear.load(in:)`; import/bundle stay (module name) |
| `iBurn/PlayaDBSeeder.swift` | `PlayaDB-\(YearSettings.playaYear).zip` | Already derived |
| `Packages/PlayaSeed/.../SeedOptions.swift` | default `--year 2026` | Default now read from `<repo-root>/iBurn/YearSettings.plist`; error if neither given |
| `iBurn/NSDate+iBurn.m` | mock-date fallback `2026-09-04T11:00:00-07:00` | `EventStart + 5d11h` (same instant for 2026) |
| `iBurn/BRCAudioPlayer.swift` | "Burning Man 2023 Audio Tour" (stale!) | `YearSettings.playaYear` |
| `iBurn.xcodeproj/project.pbxproj` | `iBurn2026*` product deps; watch CityGeo `data/2026/geo/*.geojson`; `MARKETING_VERSION = 2026.2` | Manual (checklist 1c/1g) |
| `Packages/PlayaAPI/Package.swift`, `Packages/PlayaDB/Package.swift` | test dep `iBurn2026APIData` | Manual (checklist 1c) |
| `PlayaGeocoder/PlayaGeocoder.xcodeproj` | `data/2026/geocoder/bundle.js` | Manual (checklist 1c) |
| BRCP `src/orggeocoder/index.js` | `data/2026/geocoder/geocoder-data.json` | Manual (checklist 1c) |
| `Submodules/iBurn-Data/Package.swift` + `data/2026/*/iBurn2026*.swift` | products, `year = 2026` | Manual (checklist 1b) |
| `iBurnWatch/BlackRockCity.gpx` | simulator Man location | Manual (checklist 1a) |
| `fastlane/metadata/en-US/release_notes.txt` | "Welcome to iBurn 2026" | Manual (checklist 1g) |
| Website `iburnapp.github.io` | header, `MapViewer('…','2026')`, `CURRENT_PLAYA_YEAR`, `embargo.js` | Manual (checklist 1f) |
| Comments, dated policy notes, previews/mock fixtures (`ArtListView`/`CampListView` previews, `MockAPIData`) | | Left alone |

## Technical Details — changes

- **New** `Packages/PlayaDB/Sources/PlayaDB/PlayaYear.swift`: `PlayaYear.load(in:)` /
  `load(contentsOf:)` read `PlayaYear` (string or number) from a YearSettings-shaped plist, for code
  that can't see the app's `YearSettings` type (watch, playa-seed). Mirrors
  `EmbargoSchedule.load`.
- `iBurn/Bundle+iBurn.swift`: typealiases + `Bundle.brc_bundledDataYears`.
- `iBurn/NSUserDefaults+iBurn.m`: `BRCEnteredEmbargoPasscodeKey()` /
  `BRCEnteredBurningManRegionKey()` built from `YearSettings.playaYear` (imports `iBurn-Swift.h`).
- `iBurn/NSDate+iBurn.m`: mock fallback from `YearSettings.eventStart`.
- `iBurn/BRCAudioPlayer.swift`: album title.
- `iBurnWatch/WatchEmbargo.swift`, `iBurnWatch/WatchSeeder.swift`: see table.
- `Packages/PlayaSeed/Sources/playa-seed/SeedOptions.swift`: `yearSettingsURL(repositoryRoot:)`,
  `yearSettingsYear(repositoryRoot:)`; `--year` optional.

### Tests
- **New** `iBurnTests/YearRolloverTests.swift`: bundled data package years == plist year; festival
  dates lie in that year and are ordered; embargo latch keys carry the year and last year's latch
  is ignored.
- **New** `Packages/PlayaDB/Tests/PlayaDBTests/PlayaYearTests.swift`: loader cases + the real
  repo plist year == `iBurn2026APIData.year`.
- `Packages/PlayaSeed/Tests/PlayaSeedTests/SeedOptionsTests.swift`: fixture root is now a temp dir
  with a `YearSettings.plist` of year **2031** (proves the default isn't a literal); new tests for
  a missing plist and for the real checkout's plist.

## Context Preservation

- The worktree's submodules were unpopulated. They were synced from the main checkout with
  `git -c protocol.file.allow=always -c submodule.<path>.url=<main checkout path> submodule update --init`.
  The iBurn-Data checkout reported `unable to create file .gitmodules: Operation not permitted`.
  The sandbox protects `.gitmodules`, so that one file is missing in the submodule's working tree;
  everything else is checked out at the pinned SHA. This doesn't affect the build. Its nested
  BlackRockCityPlanner submodule is not checked out here, so BRCP paths were read from the main
  checkout.
- Issue #182: Apple applies an App Store Connect name change only when a version passes review.
  The TestFlight title therefore stays on last year's name until the first release of the new
  season is approved. Testers suggested dropping the year from the name.
- Upgrade behaviour, noted in checklist 1e: an install with last year's `PlayaDB.sqlite` skips the
  seed restore and re-imports the JSON on first launch, because `update.json` is newer.
  Favourites keyed by last year's uids go dangling.
- `.gitmodules` / private-public repo flip and the passcode hash are handled elsewhere. The
  passcode is never recorded in Docs.

## Cross-References
- `Docs/RELEASE_CHECKLIST.md` §1 (new "Year Rollover Checklist"; the old Yap-era list was replaced,
  and the §3 Yap-seed item is marked obsolete).
- `Docs/2026-07-03-2026-year-update-plan.md`: the canonical 2025 → 2026 walk-through.
- `Submodules/iBurn-Data/CLAUDE.md`: pipeline commands.

## Possible follow-ups (not done)
- Rename the iBurn-Data SwiftPM products to year-agnostic names (`iBurnAPIData`, …), keeping
  `data/<YEAR>` paths. That would delete checklist 1c's import, pbxproj and Package.swift edits.
  It's a cross-repo change that has to be pushed to iBurn-Data first.
- Restore the bundled seed when the existing DB's year differs from the bundle's, instead of a slow
  JSON re-import on upgrade.

## Expected Outcomes
- No behaviour change for 2026: every derived key and path resolves to the same string as before.
  The one exception is the watch latch keys, which gain a `-2026` suffix. Post-event that's
  harmless, and the phone re-sends its unlock.
- For 2027: bump `YearSettings.plist` and walk §1 of the checklist. The guard tests fail until the
  data package years match.

## Verification
- `swift test --package-path Packages/PlayaSeed`: 22 passed.
- `swift test --package-path Packages/PlayaDB`: 379 passed (includes `PlayaYearTests`).
- `xcodebuild -scheme iBurn` (also builds iBurnWatch): succeeded.
- `xcodebuild test -scheme iBurnTests`: 711 tests, 0 failures (includes the 3 `YearRolloverTests`).
- PlayaAPI was untouched and not re-run.
- Destination: an iPhone Air simulator on **iOS 27.3**. The CLAUDE.md default
  `iPhone 18 Pro Max, OS=27.0` no longer resolves on this machine (only the 27.3 runtime is
  installed), so the first attempt failed with "Unable to find a device matching the provided
  destination specifier".
- The worktree also lacked the gitignored `BRCSecrets.m`, `InfoPlistSecrets.h` and
  `GoogleService-Info.plist`. They were copied from the main checkout; they stay gitignored and
  uncommitted.

## PR #262 review follow-up (2026-12-19)
Review nits on iBurnApp/iBurn-iOS#262, fixed in a second commit on `year-rollover-2027`:
1. `Packages/PlayaSeed/Sources/playa-seed/SeedOptions.swift`: the plist default year now goes
   through the same `validatedYear(_:)` (2001–2999, "Invalid year: …") as `--year`. A bad plist
   year throws instead of building e.g. `PlayaDB-27.zip`; an explicit valid `--year` still wins.
   New test `testImplausiblePlistYearIsRejectedLikeTheFlag`.
2. `iBurnWatch/WatchSeeder.swift`: the watch can't see the app's `CurrentAPIData`
   (Bundle+iBurn.swift is app-only), so WatchSeeder declares its own
   `typealias CurrentAPIData = iBurn2026APIData` next to the import; `seedIfNeeded` uses the alias.
   Checklist §1c and the Bundle+iBurn.swift header comment name it as a hand edit.
3. `iBurn/Bundle+iBurn.swift`: `brc_mapCacheDirectory` is keyed by `CurrentMap.year` again, not
   `YearSettings.playaYear`, so bumping the plist before new tiles land can't cache 2026 tiles in
   the 2027 folder. Checklist §1 intro notes the exception.
4. `.claude/skills/drive-app/references/flows.md` still names the old watch keys; the sandbox
   blocks writes under `.claude/skills`, so the replacement text was handed back for a manual edit.
