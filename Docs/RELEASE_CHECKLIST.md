# iBurn iOS — Release Checklist

A **maintained, year-over-year** checklist for shipping an iBurn release to TestFlight and the
App Store. This is not a dated session doc — update it in place whenever a release surfaces a new
gotcha, and re-use it every season.

Companion runbooks (read these for the *how*; this file is the *what*):

- `Docs/2026-07-03-2026-year-update-plan.md`: annual rollover master runbook (section 1 below is the checklist form)
- `Docs/2026-07-18-api-data-refresh.md` — API fetch + seed regeneration
- `Docs/2026-08-06-placement-data-embargo-and-passcode.md` — embargo tiers + unlock passcode
- `Submodules/iBurn-Data/CLAUDE.md` and `scripts/BlackRockCityPlanner/CLAUDE.md` — data pipelines

> **Public document.** Never record the embargo passcode, its hash, or where embargoed data comes
> from in this file. Secrets live in gitignored `iBurn/BRCSecrets.m` and in GitHub Secrets.

---

## First-2026-Build Status (2026.0 / build 110, as of 2026-08-17)

Snapshot for the first 2026 App Store submission. Replace this section wholesale each season.

**Verified / done**

- [x] Year rollover complete — `YearSettings.plist` on 2026 (Aug 30 – Sep 7, new Man coordinates),
      packages renamed `iBurn2026*`, database file bumped, embargo defaults key re-armed.
- [x] Both year-hardcoded geocoder paths bumped to `data/2026`
      (`PlayaGeocoder.xcodeproj` `bundle.js` reference + BRCP `src/geocoder/index.js`).
- [x] Two-tier embargo shipped: camps + camp-hosted events unlock at `CampLocationUnlock`
      (2026-08-23T07:01Z), art + art-located events at `EventStart`.
- [x] Camp boundary map layers embargo-gated (`CampLayerVisibility` → `MapLayerManager`),
      live re-resolve on `.BRCEmbargoDidClear`.
- [x] Annotation gating routed through the pure `MapRegionAnnotationFilter` seam, covered by
      `EmbargoTierTests`.
- [x] Real placement geojson dropped into `Map.bundle` (Aug 9) — outlines + labels non-empty and
      gated; no `MOCK_LOCATIONS` sentinel present in `APIData.bundle`.
- [x] Data refreshed Aug 11 (iBurn-Data `179f801`): API counts 331 art / 1190 camps / 2606 events /
      495 MVs; placement re-applied (1183 camps with distinct centroid GPS); tiles regenerated for
      the upstream Point 3 CPN move; PlayaDB suite 291 green.
- [x] Seeds regenerated Aug 11 from that data and **verified on-sim**: fresh install restores both
      seeds instantly (log: `PlayaDB seed restored`), and a backdated `update_info` + deleted row
      correctly triggered a full re-import from the newer bundled JSON.
- [x] Data refreshed again Aug 16 (iBurn-Data `4743806`): 334 art / 1187 camps / 2635 events /
      494 MVs; placement re-applied; PlayaDB suite 330 green. Logged in
      `Docs/2026-08-16-camp-boundary-embargo-tier.md`.
- [x] **Data refreshed Aug 17 (iBurn-Data `7979d35`) — current shipping snapshot:** 334 art /
      1187 camps (1180 placed, 0 at null island) / 2629 events (5313 raw occurrences, 6 duplicate
      uids deduped on import) / 494 MVs; `apply_placement.js` re-run (mandatory after every fetch —
      `fetch_and_geocode.js` overwrites camp GPS with geocoder points), 1178 camps back on their
      footprint centroids, outlines/labels byte-identical at 1178 features, 17 conflicts all
      resolved API-wins. No tile regen (GIS submodule unchanged), no new placement drop.
      20 art records at GPS `0,0` (4 are BMorg test rows) shipped as-is, same as Aug 11/16.
      Details: `Docs/2026-08-17-api-refresh-and-release-prep.md`.
- [x] Seeds regenerated Aug 17 from that data (`playa-seed --fetch-media`): both
      `iBurn/PlayaDB-2026.zip` and `iBurnWatch/PlayaDB-2026.zip` at 2 × 3048 KB
      (334 art / 1187 camps / 5300 occurrences / 494 MVs / 1580 thumbnail colours; 1 new
      thumbnail committed in the submodule). Legacy Yap seed `iBurn/iBurn-2026.zip` re-harvested
      same day (7083 rows, restore-verified on a fresh install; Part C of
      `Docs/2026-07-18-api-data-refresh.md` — note the new step 0: remove the stale zip from
      the build before harvesting).
- [x] `MARKETING_VERSION = 2026.0` on all targets; `CURRENT_PROJECT_VERSION = 110` on **both**
      app and watch targets. The watch target has now lagged the app twice — 108 while the app
      was 109 (fixed 2026-08-11) and 109 while the app was 110 (fixed 2026-08-17). **Check all
      four `CURRENT_PROJECT_VERSION` entries in `project.pbxproj` after every build bump**; the
      two iBurnWatch configs are the ones carrying `INFOPLIST_KEY_WKApplication = YES`.
- [x] CI/deploy/PR workflows moved to `macos-26-arm64` + Xcode 26.6 (was 16.4, which predates the
      iOS 26 SDK) with iPhone 17 Pro test destinations. Runner image confirmed to ship 26.6.
- [x] Mock-data ship guards in place at all three layers (playa-seed, `MockDataShipGuardTests`,
      deploy.yml "Refuse mock placement data").
- [x] Nearby-screen / nearby-card embargo leak found in the Aug 11 audit (region-sourced
      art/camps/events with no tier gate — presence and rank leak placement) and gated like the
      map path, with `.BRCEmbargoDidClear` restart on unlock.
- [x] **Watch app had no embargo gating at all** (found in the Aug 12 watch audit: list
      distances, metre-precision Nearby, Navigate with live bearing — `BRCEmbargo` was
      iOS-only). Fixed via the shared `LocationEmbargo` seam in PlayaDB + `WatchEmbargo`
      glue; phone passcode unlock latches over `PeerSyncManager`. Verified locked on an
      erased Ultra 3 sim (`375e0399`).
- [x] SwiftUI detail share button now emits real iburnapp.com deeplinks via the
      `ShareURLBuilder` seam (it previously shared a plain string; locked tiers omit
      lat/lng/addr) (`9a38cc78`).
- [x] Watch scheme builds clean at 2026.0 (109, now 110); watch seed restore verified on-sim
      (331/1190/2587/5240). Five locked-state 410×502 watch screenshots in
      `fastlane/screenshots/watch/en-US/` (ASC natives at 422×514 kept alongside).

**Pending / needs human action before tagging**

- [ ] App Store metadata entry (release notes / description / keywords / screenshots) —
      drafts live in `fastlane/metadata/en-US/`; still must be pasted into App Store Connect.
- [ ] Full test pass + archive on the release commit. (Aug 17: `iBurnTests` and PlayaDB (330)
      both green against the Aug 17 data — `MockDataShipGuardTests` and `EmbargoTierTests`
      included — but no archive has been cut.)
- [ ] Passcode distribution to authorized early users (Placement etc.).

*(Removed from this list 2026-08-12: `UPDATES_URL` secret verification and public `data/2026/`
publish — those assumed an in-app OTA data-update feature, which does not exist in 2026. See §5.)*

---

## 1. Year Rollover Checklist

Do the structural pass in June/July, once BMorg has announced the dates and published the city
plan. Then refresh data through August (sections 2–3). Everything here is year-stamped and goes
silently wrong if you miss it. The canonical walk-through of a real rollover is
`Docs/2026-07-03-2026-year-update-plan.md` (2025 → 2026). Read it alongside this list.

**Single source of truth.** Since 2026-12-19 the app, the watch and `playa-seed` all read the year
from `iBurn/YearSettings.plist` (`PlayaYear`). Derived from it, with no edit needed:

- the embargo latch keys `kBRCEntered<YEAR>EmbargoPasscodeKey` / `…BurningManRegionKey`
  (`NSUserDefaults+iBurn.m`) and the watch's `embargoUnlockedFromPhone-<YEAR>` /
  `embargoRegionSeen-<YEAR>` (`WatchEmbargo.swift`). A new year re-arms both devices' embargo.
- the seed resource names `PlayaDB-<YEAR>.zip` (`PlayaDBSeeder.swift`, `WatchSeeder.swift`) and
  `playa-seed`'s default `--year`.
- the map tile cache folder `Application Support/iBurn/<YEAR>/Map` (`Bundle+iBurn.swift`). This
  one follows the bundled Map package's year (`CurrentMap.year`), not the plist, so the cache
  only moves when the new tiles actually ship.
- the `iBurn (Mock Date)` fallback date: festival Friday, 11 am (`NSDate+iBurn.m`).
- the audio tour's Now Playing album title (`BRCAudioPlayer.swift`).

`YearRolloverTests` (iBurnTests) and `PlayaYearTests` (PlayaDB) fail when the plist year and the
bundled iBurn-Data package year disagree, or when the festival dates aren't in that year.

### 1a. Dates and embargo — `iBurn/YearSettings.plist`

- [ ] `PlayaYear` → the new year (a string).
- [ ] `EventStart` / `EventEnd` → gate opening and the last day (Exodus). Use the
      midnight-PDT-as-UTC convention, `YYYY-MM-DDT07:00:00Z`. *Why:* these drive the event list's
      day range, the gate countdown, `isEventOver`, and the **art** embargo (art unlocks at
      `EventStart` plus a playa GPS fix, or the passcode).
- [ ] `CampLocationUnlock` → 12:01 am PDT on the Sunday a week before gates
      (`YYYY-MM-DDT07:01:00Z`). *Why:* this is the camp-tier embargo date in the API ToS. A
      missing key falls back to `EventStart`, which is stricter, so camps would stay locked past
      the date the ToS allows. That regression makes no noise.
- [ ] `ManCenterLatitude` / `ManCenterLongitude` → from the year's measurements PDF / GIS.
      *Why:* map centring, distance sorting, the Burning Man region circle (art embargo) and the
      geocoder origin all hang off it. Also update the watch simulator's
      `iBurnWatch/BlackRockCity.gpx`.
- [ ] Re-check the embargo policy with BMorg (tiers, dates). Get the **new year's unlock passcode
      hash** into gitignored `iBurn/BRCSecrets.m`. Never put the passcode or its hash in this
      repo's Docs or commits.
- [ ] Website embargo dates: `iburnapp.github.io/assets/js/embargo.js` (the per-year `camp` / `art`
      entries and `DEFAULT_YEAR`) must match the plist.

### 1b. iBurn-Data `data/<YEAR>/` layout (submodule)

Start by copying `data/<PREV>/` to `data/<YEAR>/`, then replace contents (see Workstream A of the
2026 runbook). The year folder must end up with:

```
data/<YEAR>/
  APIData/   iBurn<YEAR>APIData.swift     APIData.bundle/{art,camp,event,mv,update,dates_info,points,credits}.json
  Map/       iBurn<YEAR>Map.swift         Map.bundle/{map.mbtiles,styles/iburn-{light,dark}.json,glyphs,sprites,camp_labels.geojson,camp_outlines.geojson}
  MediaFiles/iBurn<YEAR>MediaFiles.swift  MediaFiles.bundle/   (thumbnails + audio tour, keyed by uid)
  geo/       streets, polygons, outline, fence, dmz, toilets, points, airport_road .geojson
  geocoder/  bundle.js, geocoder-data.json, config.json, hardcoded_locations.js
  layouts/   layout.json, poi.json, toilet.json
  placement/ BMorg placement drop + README (arrives ~a week before gates)
  org-datasets/ the year's city-plan / measurements PDFs and notes
```

- [ ] Delete stray build artifacts copied from last year (old seed zips, `.DS_Store`).
- [ ] In each `iBurn<YEAR>*.swift`, rename the file and the enum and set `public static let year`.
      `YearRolloverTests` checks these three `year`s against the plist.
- [ ] Root `Package.swift`: products, targets and test targets `iBurn<PREV>*` → `iBurn<YEAR>*`,
      `path:` → `data/<YEAR>/…`. Also rename `Tests/iBurn<YEAR>*Tests`.
- [ ] Clear last year's placement: `camp_labels.geojson` / `camp_outlines.geojson` become **empty
      FeatureCollections** until the new placement drop. *Why:* they're last year's real
      addresses.
- [ ] Map styles: `asset://iBurnData_iBurn<YEAR>Map.bundle/…` in **both** light and dark JSON
      (glyphs and camp geojson sources). *Why:* a stale bundle name loads nothing and doesn't fail
      the build.
- [ ] Commit in the submodule.

### 1c. App repo — the remaining literal year references

The data package products are year-named, so these few edits are still manual:

- [ ] `iBurn/Bundle+iBurn.swift`: three `import iBurn<YEAR>…` lines and the three
      `typealias Current… = iBurn<YEAR>…`. The rest of the app goes through the typealiases.
- [ ] `iBurnWatch/WatchSeeder.swift`: `import iBurn<YEAR>APIData` and its own
      `typealias CurrentAPIData = iBurn<YEAR>APIData` (the watch target can't see the app's alias).
- [ ] `iBurn.xcodeproj/project.pbxproj`: the `XCSwiftPackageProductDependency` product names
      (`iBurn<YEAR>APIData` ×2, `Map`, `MediaFiles`). Also the watch's **CityGeo** file references
      to `Submodules/iBurn-Data/data/<YEAR>/geo/*.geojson` (toilets, fence, streets, polygons,
      points). *Why:* a stale path keeps building and quietly ships last year's city geometry to
      the watch. Easiest: `sed` the pbxproj, then reopen in Xcode.
- [ ] `Packages/PlayaAPI/Package.swift` and `Packages/PlayaDB/Package.swift`: the test-target
      dependency `iBurn<YEAR>APIData`. Then the test imports
      (`BundleDataIntegrationTests`, `PlayaDBRealDataTests`, `PlayaYearTests`), and the record-count
      assertions in `PlayaDBRealDataTests`.
- [ ] Geocoder, both paths, every year:
      - [ ] `PlayaGeocoder/PlayaGeocoder.xcodeproj/project.pbxproj`: the `bundle.js` reference
            `Submodules/iBurn-Data/data/<YEAR>/geocoder/bundle.js`.
      - [ ] BlackRockCityPlanner `src/orggeocoder/index.js`:
            `require('../../../../data/<YEAR>/geocoder/geocoder-data.json')`. Also the legacy
            `src/geocoder/index.js` (`data/<YEAR>/layouts/layout.json`) if it's still used.
      *Why:* neither fails the build. The app just reverse-geocodes to **last year's street names**.
- [ ] Re-date test fixtures into the new event window (`iBurnTests/Fixtures/*/event.json`,
      `MockServices`, `PlayaAPITestHelpers/MockAPIData.swift`). *Why:* occurrences outside
      `EventStart…EventEnd` are dropped, so last year's fixtures import **zero events** and raise
      no error.
- [ ] Bump the submodule pointer and `Package.resolved` once the submodule commit exists.
- [ ] Sweep for stragglers:
      `rg -n '20[0-9]{2}' iBurn iBurnWatch Packages/*/Sources PlayaGeocoder -g '!*Tests*'`.
      Expect only comments, dated policy notes, and preview/mock fixtures.

### 1d. Data pipeline (BlackRockCityPlanner, in the submodule)

Commands live in `Submodules/iBurn-Data/CLAUDE.md`. In order:

- [ ] Hand-edit `layouts/layout.json` from the city plan: Man centre, `fence_distance`, cStreet
      names and radii, plazas, tStreets. Carry `poi.json` / `toilet.json` over, then correct them.
- [ ] `node src/cli/generate_all.js -d ../../data/<YEAR>` → `geo/*.geojson`. Spot-check street
      names and the Man position.
- [ ] Geocoder: `build_geocoder_data.js --year <YEAR>` then
      `browserify src/orggeocoder/index.js -o ../../data/<YEAR>/geocoder/bundle.js`. Rebuild after
      **any** layout change. Smoke-test a radial-and-annular intersection, a plaza, and a
      distance-based address. Check `hardcoded_locations.js` for last year's entries.
- [ ] API fetch: `fetch_and_geocode.js --year <YEAR> --layout … --output …/APIData.bundle`
      (needs `BMORG_API_KEY`). Early-season pulls have all-`null` locations; re-run through August.
      Sections 2–3 cover freshness and the seeds.
- [ ] Map tiles: `tippecanoe` from the official `innovate-GIS-data/<YEAR>` GeoJSON once BMorg
      publishes it. Until then use the generated-geo fallback (`-t "$TMPDIR"` under the agent
      sandbox). The `points` layer needs an uppercase `NAME` for POI sprites.
- [ ] Placement (around a week before gates): vendor the drop into `data/<YEAR>/placement/`, then
      run `scripts/apply_placement.js` → `Map.bundle/camp_{labels,outlines}.geojson`.
- [ ] Media: `swift run --package-path Packages/PlayaSeed playa-seed --fetch-media` downloads
      missing thumbnails into `MediaFiles.bundle`. Commit them in the submodule.
- [ ] Android uses the same geocoder bundle and copies it by hand, so tell whoever owns Android.

### 1e. Seeds

- [ ] `swift run --package-path Packages/PlayaSeed playa-seed --fetch-media`, with no `--year`:
      it reads `PlayaYear` from the plist and writes `iBurn/PlayaDB-<YEAR>.zip` and
      `iBurnWatch/PlayaDB-<YEAR>.zip`. Delete last year's zips. They're gitignored but would
      still sit in the folder-synced targets' bundles.
- [ ] Know what happens on upgrade: an install that already has last year's `PlayaDB.sqlite`
      skips the seed restore (`skippedDatabaseExists`). It then re-imports the bundled JSON on
      first launch, because `update.json` is newer. That works but is slow, and favourites keyed
      by last year's uids no longer match anything.

### 1f. Website — `/Users/chrisbal/Documents/Code/iburnapp.github.io`

- [ ] `_includes/intro_header.html`: the "iBurn <YEAR>" headline and the "we'll be back" line.
- [ ] `index.html`: `new MapViewer('intro-map-container', '<YEAR>')`, and add `data/<YEAR>/map/`
      (styles + tiles for the web map).
- [ ] `assets/js/deeplink-handler.js`: `CURRENT_PLAYA_YEAR`. *Why:* share links that omit `?year=`
      resolve against it.
- [ ] `assets/js/embargo.js`: add the year's `camp` / `art` dates and bump `DEFAULT_YEAR` (see 1a).

### 1g. App Store, TestFlight and versioning

- [ ] `MARKETING_VERSION` → `<YEAR>.0` on all four build configs (iBurn + iBurnWatch, Debug +
      Release). Reset `CURRENT_PROJECT_VERSION` only if ASC allows it. Keep phone and watch
      identical either way (section 6).
- [ ] **App name in App Store Connect** (the name TestFlight shows). *Why:* issue #182, "Your beta
      is titled 2024…it's 2025". Apple only applies a display-name change when a new version
      passes review, so the beta keeps last year's title until the first new-year release ships.
      Rename it with the **first** submission of the season, not the last. Better still, drop the
      year from the ASC name, as testers suggested in #182.
- [ ] `fastlane/metadata/en-US/release_notes.txt` ("Welcome to iBurn <YEAR>…"),
      `description.txt` and `keywords.txt`: rewrite for the year.
- [ ] Screenshots retaken for the new map and data, without embargoed placement (section 9).
- [ ] App Review notes still explain the embargo dates for the new year.

## 2. Data Freshness

- [ ] API re-fetched for the current year (`fetch_and_geocode.js -y <YEAR>`), with real geocode
      success counts once placement drops. *Why:* early-season pulls have all-`null` locations.
- [ ] `update.json` timestamps refreshed and strictly `.iso8601` (**no fractional seconds**).
      *Why:* PlayaAPI decoding is strict and will throw.
- [ ] `update.json` has only `{file, updated}` top-level keys. *Why:* the legacy Yap importer
      crashes at launch on any extra key.
- [ ] Record counts sanity-checked against expectation (art / camps / events / MVs).
- [ ] `dates_info.json` range + major events match the year.
- [ ] Placement applied: camps geocoded, `camp_outlines.geojson` + `camp_labels.geojson` in
      `data/<YEAR>/Map/Map.bundle/` are real (not empty FeatureCollections, not last year's).
- [ ] GIS / map tiles regenerated from the official BMorg dataset for the year (or the generated-geo
      tippecanoe fallback if the org hasn't published). Bounds and street names spot-checked.
      *Note:* tippecanoe needs `-t "$TMPDIR"` under the agent sandbox.
- [ ] Geocoder `bundle.js` rebuilt after **any** `layouts/layout.json` change, and smoke-tested on a
      few addresses (a radial-and-annular intersection, a plaza, a distance-based address).
- [ ] Map styles reference the current year's asset bundle
      (`asset://iBurnData_iBurn<YEAR>Map.bundle`) in both light and dark JSON.
- [x] Media/thumbnails downloaded for new records; audio tour present if released.
      *2026:* audio tour landed 2026-08-19 (86 tracks + intro). One camp's `thumbnail_url`
      is the literal `"processing"` upstream (bmorg pipeline never finished); PlayaAPI now
      decodes such values as no-image, so every *real* referenced thumbnail is bundled.
- [ ] URL sanitization held: no user-entered `url` values with spaces/commas.
      *Why:* strict `URL` decoding in PlayaAPI throws on them.
- [ ] No null-island (0,0) GPS records and no upstream test rows in the shipped JSON.
      *Why:* Aug 2026's `art.json` carried 17 records at `0,0` (rendering as 4,800-hour
      walks before the `PlayaDistanceString` clamp) including 4 BMorg test entries
      ("deputy test", "spec", "WG Test"…). The display clamp hides the distances, but the
      records still ship — filter or fix them at refresh time.

## 3. Seeds Regenerated

Run `swift run --package-path Packages/PlayaSeed playa-seed --fetch-media` — one run writes both
PlayaDB copies.

- [ ] `iBurn/PlayaDB-<YEAR>.zip` regenerated *after* the final data commit.
- [ ] `iBurnWatch/PlayaDB-<YEAR>.zip` regenerated (phone and watch restore from their own bundle).
- ~~Legacy `iBurn/iBurn-<YEAR>.zip` (Yap seed) regenerated~~ — **obsolete since Yap was removed
      (2026-09-12).** The PlayaDB zips are the only seeds now. Kept as history: in 2026 the Yap
      seed was a separate hand harvest that was missed on the Aug 22 and Aug 27 refreshes (see
      below).
- [ ] Seed timestamps are newer than the API bundle they were built from.
      *Why:* the zips are gitignored and easy to leave stale; a stale seed ships last week's data
      and only re-imports if `needsImport` notices the bundled JSON is newer.
      *Real miss:* after the Aug 22 and Aug 27 data refreshes only the PlayaDB seeds were rebuilt.
      The Yap seed stayed on Aug 17 timestamps, so `BRCDataImporter` skipped nothing and every
      fresh install ran the full ~3 min Yap boot-import — the exact code path of Crashlytics
      `efdd7241b125f5b06e18abc22ba48e6c` (`YapDatabaseViewPage insertRowid` EXC_BAD_ACCESS).
      Re-harvested Aug 28; details in
      `Docs/2026-08-28-maplibre-voiceover-crash-and-boundary-passcode.md`.
- [ ] New thumbnails committed to `MediaFiles.bundle` in the submodule.
- [ ] Row counts verified on-device after a fresh install (see the `drive-app` skill).

## 4. Embargo Verification

The highest-stakes section. A leak here is a real-world problem, not a bug.

- [ ] Two-tier unlock dates correct for the year: camps + camp-hosted events at
      `CampLocationUnlock`; art + art-located events at `EventStart`.
- [ ] **The unlock rule is strict on both platforms** (since 2026.0). A tier's locations are
      shown only when

          passcodeUnlocked || (inRegion && now >= <tier unlock date>)

      A date alone never unlocks anything: the device clock is user-settable, so the old
      "after `EventStart`" check was defeated by moving Settings ▸ Date & Time forward — and
      it *latched* that into the passcode flag, unlocking the device for the season. The
      un-forgeable half (having been inside `BRCLocations.burningManRegion`) is what
      persists: `kBRCEntered<YEAR>BurningManRegionKey` on the phone,
      `embargoRegionSeen` on the watch. One rule, one implementation:
      `PlayaDB.LocationEmbargo`, adopted by `iBurn/EmbargoService.swift` (which `BRCEmbargo`
      now merely fronts) and `iBurnWatch/WatchEmbargo.swift`.
      *Consequence — check before every submission:* **off-playa users, including App Review,
      now always see a locked map.** Nothing unlocks by waiting. The App Store Connect review
      notes must therefore carry unlock instructions and the passcode (private ASC field
      only — never in this repo). Same for TestFlight testers who want to see locations from
      home.
      *Consequence for users:* someone at home stays locked past the unlock dates unless they
      enter the passcode. Accepted for 2026.0; a server-side design for no-GPS auto-unlock is
      2027 work.
- [ ] No `MOCK_LOCATIONS` sentinel in `data/<YEAR>/APIData/APIData.bundle/`.
- [ ] `camp_outlines.geojson` / `camp_labels.geojson` are not the previous year's fixtures
      (the deploy workflow greps for `<name>_<lastyear>`).
- [ ] `MockDataShipGuardTests` green (this is the in-app copy of the same guard).
- [ ] **Audit every new annotation / location surface added this season.** Any code path that can
      put a coordinate on screen — map annotations, callouts, address strings, search results,
      "nearby" cards, watch complications, widgets, deep links, exports — must route through the
      embargo check (`MapRegionAnnotationFilter` is the pure, testable seam for the map path) and
      have a unit test for the locked case. *Why:* the 2026 camp-boundary layers rendered
      unconditionally for a full year because the style JSON bypassed `BRCEmbargo` entirely.
      Assume any surface written since last season is ungated until proven otherwise.
      *Known-ungated but unreachable in 2026.0:* the AI "Right Now" flow
      (`iBurn/AISearch/RightNowViewModel.swift` / `RightNowWorkflow.swift`) takes a region with
      no embargo check — it ships dark behind `featureFlag.search.useAI` (default off). Gate it
      before that flag ever defaults on.
      *Live-refresh note:* both remaining unlock paths post `.BRCEmbargoDidClear` — passcode
      entry (`EmbargoPasscodeViewModel`) and region entry (`BRCAppDelegate
      -enteredBurningManRegion`, which posts only when the verdict actually flips). The one
      case with no live refresh is a tier's date arriving while the app is already running on
      playa (nothing re-evaluates on a timer); locations appear on the next relaunch, or the
      next region callback.
- [ ] **The watch target gates through `WatchEmbargo`/`LocationEmbargo`, not `BRCEmbargo`** —
      any new watch surface must call `WatchEmbargo.distance(for:from:)` /
      `canShowLocation(for:)`. `BRCEmbargo` is invisible to the watch target, so an iOS-side
      audit passes while the watch leaks (exactly what shipped-almost-happened in 2026.0:
      the watch had zero gating until the Aug 12 audit). Watch unlock = same dates from the
      shared `YearSettings.plist` + phone-passcode latch via `PeerSyncManager`.
- [ ] Share/deeplink URLs (`ShareURLBuilder`) omit lat/lng/addr for locked tiers — covered by
      `ShareURLBuilderTests`; keep those green and re-audit if new params are added.
- [ ] Manual sim check: fresh install → locked state hides camp outlines even with
      "Show Camp Boundaries (Always)" enabled → unlock reveals them live, without relaunch.
      Unlock for this check with the passcode, or by simulating a playa fix
      (`xcrun simctl location <UDID> set 40.7864,-119.2065`) once the tier's date has passed —
      **not** by moving the clock, which no longer unlocks anything.
- [ ] Manual sim check: locked state shows no coordinates in list rows, detail views, or search.
- [ ] Passcode: hash present in gitignored `iBurn/BRCSecrets.m` and in the
      `EMBARGO_PASSCODE_SHA256` GitHub secret; unlock verified in the sim.
- [ ] **Nothing embargoed in the public repo.** No placement data pushed to public
      `iBurnApp/iBurn-Data` before the org releases it.
- [ ] **Nothing embargoed in screenshots.** App Store screenshots and any marketing images must be
      captured in the locked state, or with fixture data — no real camp locations, no camp outlines.
- [ ] **Nothing embargoed in `Docs/`, commit messages, or PR descriptions.** This directory is
      public: no passcode, no hash, no provenance details about where restricted data comes from.

## 5. OTA Updates — not a 2026 feature

There is **no in-app remote data-update feature** in 2026 (possible 2027 work). Data ships only
inside app builds: the pre-baked seed plus bundled JSON, with `needsImport` re-importing when a
build ships JSON newer than the seeded DB (this path is verified — see §3). Consequences:

- [ ] Mid-event data refreshes require **point releases** (`<YEAR>.1`, `.2`, …) — keep the archive
      lane warm and budget for App Review turnaround during the event.
- [ ] Public `iBurnApp/iBurn-Data` publishing still matters for the open-source project and the
      Android app, but on the *post-release* schedule (§10), not as a ship blocker.

If OTA lands in 2027, restore these checks: `UPDATES_URL` secret re-pointed to the year's public
`update.json` (verify manually — secrets can't be diffed); the public repo serves that path with a
200 and valid JSON; `data/<YEAR>/` published with embargo timing respected; an in-app update
verified to apply cleanly over a shipped seed.

## 6. Versioning

- [ ] `MARKETING_VERSION` set on **both** the `iBurn` and `iBurnWatch` targets (Debug *and* Release
      configurations — there are four build-config entries in total).
- [ ] `CURRENT_PROJECT_VERSION` **identical** on the `iBurn` and `iBurnWatch` targets.
      *Why:* App Store Connect rejects a paired watch app whose build number doesn't match the
      phone app. This has drifted before — 2026.0 sat at app 109 / watch 108.
- [ ] Build number is higher than the last uploaded build for this marketing version.
- [ ] `git status` clean of accidental pbxproj noise before committing — `xcodebuild` flips
      `DEVELOPMENT_TEAM`; revert that rather than committing it.

## 7. Tests

- [ ] `xcodebuild test -scheme iBurnTests` green, including `MockDataShipGuardTests` and
      `EmbargoTierTests`.
- [ ] `swift test --package-path Packages/PlayaDB` green (embargo-dependent tests may legitimately
      *skip* pre-drop — confirm they run once real locations exist).
- [ ] `swift test --package-path Packages/PlayaAPI` green.
- [ ] Watch scheme (`iBurnWatch`) builds.
- [ ] `iBurn (Mock Date)` scheme launches and lands inside the event week.
- [ ] Manual flow pass per `.claude/skills/drive-app/references/flows.md`; update that doc if
      reality has diverged.
- [ ] **Launch on an iPad simulator** (e.g. iPad Pro 13-inch, current iOS) — fresh install through
      onboarding *and* a second launch, in both orientations. *Why:* iPad's floating top tab bar
      puts views in a different hierarchy than iPhone's docked bottom bar; 2026.0 shipped a
      launch-blocking `no common ancestor` constraint crash that no iPhone run could ever hit.

## 8. Build / Archive

- [ ] `git submodule update --init --recursive` — submodule pointer is at the intended data commit.
- [ ] `pod install` after any Podfile change.
- [ ] Local secret files exist: `iBurn/BRCSecrets.m`, `iBurn/InfoPlistSecrets.h`,
      `iBurn/GoogleService-Info.plist` (CI regenerates these from GitHub Secrets).
- [ ] Xcode version pinned in `.github/workflows/{ci,deploy}.yml` (`DEVELOPER_DIR` **and**
      `xcode-version`) matches what the app actually builds with locally, and is available on the
      runner image. *Why:* an SDK-version mismatch fails late, inside the archive step.
- [ ] Archive builds from `iBurn.xcworkspace` (never the `.xcodeproj`), scheme `iBurn`, Release.
- [ ] `bundle exec fastlane ios beta` succeeds locally or via the deploy workflow.
- [ ] dSYMs uploaded to Crashlytics (the `beta` lane does this; `refresh_dsyms` covers Apple-signed
      rebuilds afterward).
- [ ] **App Store Connect variant sizes are under Apple's 200 MB cellular-download cap** — check
      "App Store File Sizes" on the build in ASC and look at the *largest* variant (iPad ran
      207 MB on build 112, over the cap; the iPhone variants were fine). The bundled media is
      the whole story — `iBurnData_iBurn<YEAR>MediaFiles.bundle` was 180 MB of a ~300 MB app.
      First lever, lossless and safe to re-run every year on the media bundle:
      ```bash
      # Submodules/iBurn-Data/data/<YEAR>/MediaFiles/MediaFiles.bundle
      jpegtran -copy none -progressive -optimize -outfile "$tmp" "$f"   # keep only if smaller
      ```
      Second lever: delete JPEGs whose filename stem appears in no `*.json` under
      `data/<YEAR>/APIData/APIData.bundle/` — nothing can reference them. Together these took
      2026 from 180 → 169 MB with zero quality loss. Do **not** lossy-recompress the JPEGs or
      the `.m4a` audio tour (already 48 kbps). See
      `Docs/2026-08-28-maplibre-voiceover-crash-and-boundary-passcode.md`.

## 9. App Store

- [ ] Release notes written for this version — `fastlane/metadata/en-US/release_notes.txt`.
- [ ] Description and keywords reviewed — `fastlane/metadata/en-US/{description,keywords}.txt`
      (keywords ≤ 100 characters including commas).
- [ ] Screenshots refreshed for the current device sizes, **captured without embargoed placement
      data** (see Embargo).
- [ ] **Screenshot pixel sizes match what ASC actually accepts** — simulator-native captures are
      usually NOT accepted sizes; aspect-resize + center-crop rather than re-shooting. As of
      2026 ASC accepts (portrait):
      - iPhone 6.5"-class: **1284×2778** (or 1242×2688) — iPhone 17 Pro Max native is 1320×2868;
        `sips --resampleWidth 1284` then `--cropToHeightWidth 2778 1284` (≈6 px off top+bottom).
      - iPad 13": **2064×2752** (or 2048×2732) — iPad Pro 13" sim is natively 2064×2752.
      - Apple Watch: **410×502** — Ultra sim is natively 422×514; scale to 410 wide, letterbox or
        crop to 502.
      Keep the untouched natives in a sibling `*-native-<WxH>/` folder; check "View All Sizes in
      Media Manager" in ASC if these numbers have drifted since 2026.
- [ ] Age rating, privacy nutrition label, and support/marketing URLs still accurate.
- [ ] App Review notes mention that location data is embargoed by the event organizer and that some
      map content unlocks on a date — reviewers otherwise see an "empty" map and may reject.
- [ ] Phased release / manual release decision made relative to gates opening.

## 10. Post-Release

- [ ] Tag the release `v<MARKETING_VERSION>` (e.g. `v2026.0`) — the deploy workflow triggers on
      `v*` tags and runs the `beta` lane.
- [ ] Confirm the deploy run passed its "Refuse mock placement data" guard.
- [ ] Verify the build appears in TestFlight and installs on a real device.
- [ ] **Public repo sync after the org releases location data** (2026: gates open 2026-08-30) —
      push `data/<YEAR>/` to public `iBurnApp/iBurn-Data`, and flip `.gitmodules` back to the
      public URL if it was pointed at the private repo.
- [ ] Push the app and submodule branches; merge to `master`.
- [ ] Watch Crashlytics for the first 24–48 hours; keep a point-release lane warm — in-event
      releases (`<YEAR>.1`, `.2`, …) are the norm.
- [ ] Update this checklist with anything that bit you this season.
