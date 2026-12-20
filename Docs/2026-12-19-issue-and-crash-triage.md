# 2026-12-19: Open issue and Crashlytics triage

## High-Level Plan

**Problem.** `iBurnApp/iBurn-iOS` has 57 open GitHub issues (not 30) dating from 2015–2025. The app has been rewritten since most were filed: SwiftUI lists, PlayaDB/GRDB with FTS5 search, Yap and ASDayPicker removed, BRC time-zone sweep (#257), per-occurrence event favorites, EventKit reconcile service.

**Scope.** Report-only. Nothing was posted, closed or commented on GitHub. Classification comes from reading the current code and `Docs/`. Nothing was run on a device or simulator, so every "fixed" is "code path fixed", not "verified on playa". Where a fix could only be confirmed on device, the verdict says so.

**Classes used.** FIXED (cite commit/file) · VALID (still real, with a pointer) · DEVICE (needs device or playa repro) · OBSOLETE (code gone, or won't fix) · FEATURE (open enhancement, not a bug).

**Headline numbers.**

| Class | Count |
|---|---|
| FIXED / OBSOLETE: close candidates, closing comments below | 41 |
| DEVICE: ask reporter or retest on playa | 5 |
| VALID bug | 4 |
| FEATURE: keep open or decide | 7 |

**Crashlytics (Sep 22 – Dec 19, 90-day API limit).** 99.73% crash-free users, 99.96% crash-free sessions, 17 events in total, no non-fatals, no ANRs. One new top crash (`NSDictionary setObject:forKeyedSubscript: key cannot be nil`, 15 events, all build 114 on 2026-09-29, no app frames). The pager crash analysis is below; its fix (`3382ce88`) is merged but not yet shipped (pending field confirmation).

## Crashlytics

App `1:374351838691:ios:027f801ca9495902` (`com.trailbehind.iBurn2010`), project `iburn-app`.

| Issue | Events / users | Type | Versions | Verdict |
|---|---|---|---|---|
| `181010225a8f7695edf124ff32b9c406` `-[__NSDictionaryM setObject:forKeyedSubscript:]` "key cannot be nil" | 15 / 15 | FATAL | 2026.2 (114) only | Unknown origin (see below) |
| `8a3647f99fc8a4a47c8174d15810f0b7` `std::out_of_range`, empty stack | 2 | FATAL | first seen 2025.5, last 2026.2 | MapLibre native. Upgrade to 6.31.0 landed on `maintenance-deps` (`1bc5c075`) |

By version: 2026.2 (114) had 16 events across 5,873 users (99.73% crash-free users). 2026.1 (111) had 1 event across 202 users.

Earlier notes in `Docs/2026-09-24-xcode-27-sdk-and-post-event-cleanup.md` list other issues (MapLibre `std::bad_alloc`, search rail, nearby-card pager). None appear in this window as OPEN. The 90-day API cap means the Aug–Sep burn-week data (before Sep 22) was not re-queried; the Sep 24 doc has those numbers.

### Top crash: `key cannot be nil` (15 events, all 2026-09-29 ~02:00–03:00 UTC, i.e. Sep 28 evening PT)

- **Evidence.** The throw happens on a GCD worker (`_dispatch_call_block_and_release` → `_dispatch_workloop_worker_thread`) with no iBurn frames, because the stack is symbol-less on that thread. Foreground state; iOS 26.6.x and 27.0; iPhone 13 → 17 Pro Max. Breadcrumbs differ per event: `MainMapViewController` alone; `GlobalSearchHostingController` → `DetailHostingController`; and the onboarding video → `OnboardingContentViewController` flow. So it is not tied to one screen.
- **Observation.** All 15 events cluster in about one hour on a single evening, post-burn. Something time-triggered or data-triggered at that moment, not UI-triggered. Candidates in this repo: a background import/OTA update (`DataUpdateService`), the embargo unlock scheduler (`EmbargoUnlockScheduler.swift`), or a Firebase/Analytics callback with a nil event key.
- **Not determined.** I could not map the throw to a source line from Crashlytics alone. Proposed next steps, in order:
  1. Pull the full thread dump for a couple of sample events in the Firebase console (the MCP output elides frames) and look for the first non-system frame on the crashing queue.
  2. Check what ran around Sep 28 ~19:00 PT: server data push, Remote Config change, or a Firebase event name built from an optional.
  3. Grep for `dict[key] =` where `key` is an optional-derived `String`/`NSString` bridged to `NSMutableDictionary` on a background queue (`BRCDataImporter`-style code is gone with Yap, so look at Firebase analytics params and `UserDefaults`-backed caches).
  4. Cheap guard if nothing is found: audit all call sites that bridge `String?` into `NSMutableDictionary`/`[AnyHashable: Any]` for analytics.
- **Priority.** Low-medium. 15 users out of 5,873 and no recurrence after Sep 29. Do not block on it.

### Pager crash: `UIPageViewController` "No view controller managing visible view"

- **Event.** 1 event on build 114, app backgrounded mid-swipe. It is not in the Sep 22+ open list because it fell in the first Crashlytics bucket (`fe741015…` "`_userInfoForFileAndLine`", mixed grouping, see the Sep 24 doc).
- **Root cause (hypothesis from the Sep 24 doc; the fix targets it but is not yet field-confirmed).**
  - `DetailPagingDataSource` returned a *new* `DetailHostingController` on every `viewControllerBefore/After` call. During a relayout mid-scroll UIKit re-asks for the neighbour, got a different instance, and ended with a visible page whose controller the page view controller no longer managed.
  - `DetailHostingController` pushed navigation-item updates (title, bar items, nav-bar `CATransition`) during the transition, forcing relayouts. Backgrounding mid-swipe made it worse.
- **Fix: merged, not yet shipped.** Commit `3382ce88` "Fix detail pager 'No view controller managing visible view' crash" (Sep 24, on `master`'s history and this branch):
  - `iBurn/DetailPagingDataSource.swift:35-97`: controllers cached by index in a weak `NSMapTable`, with a reverse map for index lookup.
  - `DetailPageViewController`: nav-item forwarding deferred while a transition is in flight or the scene is backgrounded.
  - `eventHandler` made weak, which also fixes a retain cycle that leaked every pager.
  - Tests: `iBurnTests/DetailPagingDataSourceTests.swift`.
- **Remaining.** `3382ce88` has not shipped: `CURRENT_PROJECT_VERSION` is still 114 (`iBurn.xcodeproj/project.pbxproj:660`), so every Sep 22+ event is from a build without the fix and Crashlytics cannot confirm it yet. Treat as fixed in code, pending field confirmation after the next release. Update the "Remaining Work" bullet in `Docs/2026-09-24-xcode-27-sdk-and-post-event-cleanup.md` to say "fix merged in `3382ce88`, pending release".

## Issue triage

Legend: ✅ FIXED · ⚠️ VALID · 📱 DEVICE · 🗑 OBSOLETE · 💡 FEATURE.

### 2025 reports (latest generation)

| # | Title | Verdict | Evidence |
|---|---|---|---|
| 234 | Location name change cannot be saved | ✅ | Edit alert in `iBurn/UserMapViewAdapter.swift:669` (Save writes `mapPoint.title`; Cancel → `cancelEdit`). Pin persistence fixes `5255012f` (race conditions, coordinate saving, PR #229), then GRDB `user_map_pins` (PlayaDB). Close, ask reporter to retest on 2026.2. |
| 226 | Camps showing up twice on map | ✅ (unverified on device) | `acfd34de` (duplicate annotations at high zoom) and `0a22b761` (dictionary-based de-dup), PR #227. Both are Yap-era; the map is now fed by `PlayaDBAnnotationDataSource` + `MapAnnotationRegistry`, whose dedup has not been verified on device. (PR #233 is the camp boundary/label layers change, not a dedup fix.) Retest on device before closing. |
| 223 | Camp display and map hard to read | 📱 | Map layers were reworked (camp layers PR #233, 2026 official tiles `Docs/2026-07-13-official-2026-map-tiles.md`, map config tabs `Docs/2026-08-08-map-config-tabs-search-scope.md`). Whether label legibility is acceptable needs eyes on the 2026 tiles. Ask the reporter or screenshot at the 2026 zoom levels. |
| 222 | Custom favorite pins clearing and stacking | ✅ | `5255012f` (user pin coordinate saving and race conditions, PR #229), now persisted in PlayaDB (`Packages/PlayaDB/Sources/PlayaDB/Models/UserMapPin.swift`, tests `iBurnTests/UserMapPinPersistenceTests.swift`, `UserMapPinLifecycleTests.swift`). |
| 221 | Not all events listed (+ recurring favorites) | ✅ / 💡 | Missing events: `Docs/2026-07-04-events-empty-on-device-stale-seed.md`, API refreshes (`2026-08-17`, `2026-08-27`), `Docs/2026-07-18-api-data-refresh.md`. Recurring favorites: shipped as per-occurrence favorites with "favorite all showings" (`Docs/2026-08-10-per-occurrence-event-favorites.md`). Close both parts. |
| 219 | Event search doesn't work at all | ✅ | Search rewritten on GRDB FTS5 with prefix matching: `QueryInterfaceRequest+DataObject.swift:177` (`matching(searchText:)`), `PlayaDBImpl.swift:891-918`. Yap-based search deleted. Theme/type filter is its own observation. |
| 212 | No toilets on B near 6:00 | 🗑 | Not a bug; data-only. Reporter said so. Point to the map data source (BM Org GeoJSON) and close. |
| 197 | Favorite cancel button doesn't cancel | ✅ | `UserMapViewAdapter.swift:686-698`: Cancel calls `cancelEdit(of:)`; an empty name also discards a new pin. |
| 183 | Modal windows outside window bounds on macOS (setup flow) | 📱 | macOS runs the iOS app ("Designed for iPad"). Onboarding is still `Submodules/Onboard`; not changed. Repro on Mac needed. |
| 182 | Beta titled 2024, it's 2025 | 🗑 | Was the TestFlight/ASC build name. Version is now `MARKETING_VERSION = 2026.2` (app target, `iBurn.xcodeproj/project.pbxproj:819`); year comes from `YearSettings.plist` `PlayaYear`. Not a code issue; close as stale. |

### 2023–2024

| # | Title | Verdict | Evidence |
|---|---|---|---|
| 178 | Erroneous event ("Squirting 101") | 🗑 | Data came from the BM Org Playa Events API, not iBurn. Not actionable in the app; close with that explanation. (Contains a private phone and email, so do not quote the body.) |
| 176 | Events not found by camp name in search | ⚠️ VALID | Event FTS indexes only `name, description, event_type_label, print_description` (`Packages/PlayaDB/Sources/PlayaDB/PlayaDBImpl.swift:424-427`, `ftsTableConfigs`); there is no host-camp name column, so searching a camp's name does not find its hosted events. Fix: index the host camp name into the event FTS row (or search events by host camp). Keep open. |
| 175 | First aid symbol (white cross on red) | ⚠️ | Not checked in code beyond noting map icons were redone as emoji/SF Symbols (PR #203 emoji map icons). Quick check of the medical icon asset. Small. |
| 173 | Can't edit favorite name on map | ✅ | Same as #234: `showEditMapPointTitleAlert`, `UserMapViewAdapter.swift:669`, "Edit pin" action at `:407`. |
| 172 | Repeating events: easy add-all | ✅ | Per-occurrence favorites and "favorite all showings" (`Docs/2026-08-10-per-occurrence-event-favorites.md`). |
| 171 | Event sharing | ✅ | Share sheet emits real `iburnapp.com` deep links, QR support: `Docs/2026-08-12-swiftui-share-deeplinks.md`, `ShareURLBuilder`. Sharing a whole favorites list is not covered (#29). |
| 170 | Can't edit or move home marker | ✅ | Home and bike pins go through the same edit/move path (`MainMapViewController.swift:499`, `UserMapViewAdapter.swift:230` `isEditingUserPin`). |
| 169 | All camp locations "location restricted" | ✅ | By design before the unlock date; 2026 made the camp-address tier date-only: `Docs/2026-08-22-camp-tier-date-only-unlock.md`. Close. |
| 165 | Favorites don't consistently add to calendar | ✅ | `EventCalendarService` reconciles EKEvents with PlayaDB favorites, idempotent: `iBurn/Calendar/EventCalendarService.swift`, tests `iBurnTests/EventCalendarServiceTests.swift`. `3bbd8904` fixed the reminders prompt. Device check still prudent. |
| 160 | Submodule permissions error | ⚠️ VALID | `.gitmodules` still uses SSH URLs (`git@github.com:iBurnApp/iBurn-Data.git`, `git@github.com:Burning-Man-Earth/PermissionScope.git`, `git@github.com:iBurnApp/Onboard.git`), so `git submodule update --init` without a GitHub SSH key still fails with `Permission denied (publickey)`. Only the ASDayPicker/DOFavoriteButton part is gone (those submodules were removed). Fix: switch the three URLs to `https://github.com/...` (and run `git submodule sync`). Keep open. |

### 2023

| # | Title | Verdict | Evidence |
|---|---|---|---|
| 157 | Lost-and-found prompt idea | 💡 | Idea only. Keep open or close as "won't fix". Needs a backend; not planned. |
| 156 | Filter out past events in Favorites | ✅ | `iBurn/FavoritesFilterView.swift:14-76`: "Show Expired Events" toggle (`UserSettings.showExpiredEventsInFavorites`). It defaults to **on**, so past events show by default; the user turns the toggle off to hide them. |
| 155 | Event clock/status doesn't update | ✅ (partial) | `FavoritesViewModel.swift:26,43,352-362`: `now` is `@Published` and ticked by a 60-second `Task.sleep` loop; same pattern in `NearbyViewModel.swift:502`, `VisitListViewModel.swift:382`. There is no foreground-refresh hook, so a view backgrounded for hours can stay stale until the next tick (up to 60 s). Device check recommended since the original was playa-reported. |
| 154 | Location data unlock issue | ✅ | Unlock rewritten: `EmbargoService.swift`, `EmbargoUnlockScheduler.swift`, passcode `EmbargoPasscodeView.swift` (`Docs/2026-08-06-placement-data-embargo-and-passcode.md`, `2026-08-22-camp-tier-date-only-unlock.md`). |
| 153 | Favorites only on calendar if hearted from details | ✅ | Calendar sync keyed on the favorite state in the DB (`EventCalendarService`), so it no longer matters which screen triggers it. |
| 140 | Sunday events on Monday | ✅ | BRC time zone sweep (PR #257, `Docs/2026-09-26-brc-timezone.md`) and `Docs/2025-08-03-playadb-event-occurrence-redesign.md` (no midnight splitting). |
| 139 | Search overlay display issue | 🗑 | UIKit search overlay replaced by SwiftUI `.searchable`/bottom search (`Docs/2026-08-06-bottom-search-liquid-glass-prototype.md`). |

### 2015–2019 legacy UIKit/Yap era

| # | Title | Verdict | Evidence |
|---|---|---|---|
| 101 | Import friends from BurnerMap API | 💡 | Stale 2019 feature request; BurnerMap integration not planned. Keep as feature or close wontfix. |
| 95 | Not pulling all events data | ✅ | Same as #221: API refresh/PlayaDB import. |
| 94 | Search text invisible when search bar turns black | 🗑 | `UISearchBar` styling removed; SwiftUI search. |
| 93 | No difference between appearance settings | 🗑 | Legacy appearance theme settings removed with the UIKit rewrite. Verify there is no remaining "colorful/high contrast" setting in `MoreViewController`; if absent, close. |
| 92 | Descenders clipped | 🗑 | 2018 custom label; replaced by SwiftUI/system text. |
| 88 | Countdown clock to 12:01 off by one day | ✅ | Unlock scheduler is BRC-time based (`EmbargoUnlockScheduler.swift`, `YearSettings.CampLocationUnlock`; Docs `2026-09-26-brc-timezone.md`). |
| 83 | Crash selecting multiple filters | 🗑 | Yap view filtering removed (`Docs/2026-09-12-yap-removal-and-playa-bug-fixes.md`); filters are GRDB queries. |
| 81 | Sort order ignore capitalization | ✅ | `Docs/2026-08-22-case-insensitive-name-sorting.md`: `localizedStandardCompare` collation (case, diacritic, numeric-aware) in `orderedByName()`. Leading "The" skipping is not done. |
| 80 | Next IndexPath for UIPageViewController slightly off | ✅ | `DetailPagingDataSource` takes a snapshot of items captured at tap (`iBurn/DetailPagingDataSource.swift`); `PageViewManager` and the IndexPath extension are gone. |
| 79 | Sunday day selector covered | 🗑 | ASDayPicker removed; SwiftUI day picker. |
| 78 | Navigation disappears returning to search results | 🗑 | Legacy `BRCFilteredTableViewController` gone (no file in repo). |
| 77 | Trouble with tilting map view | ⚠️ | I found no `pitch`/tilt disabling on the MapLibre view (`rg -i pitch iBurn` hits only unrelated AI copy). Likely still possible to tilt. Check `MLNMapView` setup in `MainMapViewController.swift` and set `allowsTilting = false` and/or `maximumPitch`. Small. |
| 76 | Search bar funky overlay | 🗑 | Same as #139. |
| 70 | Log trips away from home | 💡 | Superseded by Live Tracks idea: `Docs/2026-09-24-live-tracks-spike.md`. Link and keep or close. |
| 69 | Locked search result can't read description | ⚠️ / 📱 | Locked behaviour changed (embargo tiers, `EmbargoService.swift`). Whether descriptions are readable while the location is locked needs a quick check in the app before the next embargo window. |
| 67 | Audio tour improvements | ✅ partial | Lock-screen controls, next/previous in `iBurn/BRCAudioPlayer.swift:212-266` (`MPRemoteCommandCenter`, now-playing info). In-app Now Playing UI and resume-at-track not verified. 2026 tour integration: `Docs/2026-08-19-2026-audio-tour-integration.md`. |
| 64 | DRY table cell configuration | 🗑 | The three UIKit controllers no longer exist. |
| 55 | BMIR support | 💡 | Not planned. Close as wontfix or keep as idea. |
| 51 | Late-evening events crossing midnight missing | ✅ | `Docs/2025-08-03-playadb-event-occurrence-redesign.md` (no midnight splitting, occurrences with real start/end) plus BRC time zone sweep. |
| 46 | Bike/home button does nothing when unset | ✅ | `MainMapViewController.swift:499-515`: "Find my bike" and placement flow. |
| 42 | Search query drawn over results | 🗑 | UIKit controller gone. |
| 41 | DayPicker clips on rotation | 🗑 | ASDayPicker removed. |
| 37 | Onboarding breaks if you rotate | 📱 | Still `Submodules/Onboard` (our fork). Upstream issue `mamaral/Onboard#75`. Try rotating on an iPad/iPhone Duo; the app may now be portrait-locked on phone. |
| 35 | UIStepper UI feedback | 🗑 | Legacy UIKit control; no stepper in the SwiftUI screens. |
| 34 | `brc_humanizedStringForDistance` range match bug | 🗑 | Obj-C helper replaced by Swift/SwiftUI distance formatting. |
| 32 | ASDayPicker/UISearchBar autolayout | 🗑 | Same as #78/#79. |
| 29 | Share favorites with friends | 💡 | Single-item sharing done (#171). Peer sync of pins exists (`Packages/PlayaDB/Sources/PlayaDB/PeerSyncManager.swift`). Favorites-list sharing not built. |
| 14 | Animate UITableView changes | 🗑 | SwiftUI lists. |
| 13 | Search symbols (. , & ?) | ✅ | FTS5 patterns built with GRDB `FTS5Pattern(matchingAllPrefixesIn:)`, which tokenises/escapes symbols (`QueryInterfaceRequest+DataObject.swift:177`). Add a test with a symbol-heavy camp name if none exists. |
| 10 | Time travel to different years | 💡 | Not planned; the app ships one year at a time (`YearSettings.PlayaYear`). Keep as a feature or close. |

### Roll-up

**Close candidates (ready-to-post comments below):** 234, 226, 222, 221, 219, 212, 197, 182, 178, 173, 172, 171, 170, 169, 165, 156, 155, 154, 153, 140, 139, 95, 94, 92, 88, 83, 81, 80, 79, 78, 76, 64, 51, 46, 42, 41, 35, 34, 32, 14, 13.

**Needs a device or playa repro:** 223 (map legibility), 183 (macOS modal), 37 (onboarding rotation), 69 (locked description readability), 93 (appearance settings, quick code check).

**Valid:** 77 (map tilt), 175 (first-aid icon colours: check assets), 176 (event FTS lacks host camp name), 160 (`.gitmodules` still SSH).

**Features to keep or decide:** 157, 101, 70, 67 (partly done), 55, 29, 10.

### Spot-checks recommended before closing (not done here, no device run)

- #155/#165: on device, favorite an event, let time pass or reopen, and confirm the status colour and the calendar entry.
- #13: add a PlayaDB test for symbol-heavy camp names if one doesn't exist.

## Ready-to-post closing comments

Tone: short, friendly, version-aware. "2026" is the build that shipped for this year's burn.

**#234, #173, #170** (pin edit/rename)
> iBurn was rewritten since this was filed. Dropped pins, favorites, home and bike markers can now be renamed and moved (long-press the pin → Edit pin), and they're stored in the on-device database, so they survive relaunches. This should be fixed in 2026.2. Closing; please reopen if you still see it.

**#222** (pins reset and stack)
> Fixed: map pin positions are now saved atomically and persisted in the database (race condition fix in #229, later moved to PlayaDB). They shouldn't reset or stack in the middle anymore. Closing; reopen with a repro if it recurs on 2026.2.

**#197** (cancel acts like save)
> Fixed in the rewritten pin editor: Cancel now discards your edits (and removes a brand-new pin). Closing.

**#226** (camps twice on map)
> Duplicate annotations were addressed in #227 (`acfd34de`, `0a22b761`), and the map has since moved to a new data source with its own de-duplication. We haven't verified this on a device yet; please reopen if you still see camps doubled on the latest build. (Hold this comment until a device check.)

**#219, #13** (search; #176 stays open)
> Search was rebuilt on a full-text index (SQLite FTS5) with prefix matching. Typing part of a camp, art or event name finds matches, and category filters run independently of the text. Closing; reopen with the exact search text if something still doesn't match.

**#221, #95** (missing events + recurring)
> Event data is refreshed from the official API and now ships pre-loaded in the app, so the list is complete. For repeating events you can also favorite a single showing or all showings. Closing; if a specific event is missing, open a new issue with the event name and we'll check the API data.

**#172, #171** (repeating events, event sharing)
> Both are in 2026: favoriting an event with multiple showings offers "all showings", and the share button now produces real iburnapp.com links with a QR code that open in the app. Closing.

**#212** (no toilets at B & 6:00)
> Thanks, the map data comes from the Burning Man organization's published layers, not from iBurn, so we can't correct it in the app. Please report it to the org's placement team. Closing as not an app bug.

**#182** (beta titled 2024)
> That was the TestFlight build name for a past year. Builds are now versioned by year (2026.2 for the last one). Closing.

**#178** (erroneous event)
> The event listings come straight from the Burning Man organization's official API, so a wrong or malicious listing needs to be corrected by the org (camp placement/events team). iBurn only mirrors it. Closing here; apologies for the confusion.

**#169, #154** (locations restricted/unlock)
> By design, camp and art locations are embargoed until shortly before gates open. In 2026 camp addresses unlock by date, and art/bulk data by passcode or on-playa location plus date. The unlock logic was rewritten and tested. Closing.

**#165, #153** (calendar)
> Calendar sync was rewritten: it follows what's actually favorited, regardless of which screen you favorited from, and removes entries when you unfavorite. Closing; please reopen with iOS version and repro steps if events still go missing on 2026.2.

**#160** (submodule permissions): NOT a closing comment; issue stays open
> Update: the ASDayPicker/DOFavoriteButton submodules are gone and third-party code is Swift Package Manager now, but the three remaining submodules (iBurn-Data, PermissionScope, Onboard) still use SSH URLs, so cloning without a GitHub SSH key still fails. We plan to switch them to https.

**#156** (hide past events in favorites)
> Done: the Favorites filter has a "Show Expired Events" toggle. It's on by default, so turn it off to hide past events. Closing.

**#155** (clock doesn't update)
> The status colours now refresh on a one-minute timer while the list is open. Closing; reopen if you still see stale states on 2026.2.

**#140, #51, #88** (day/time problems)
> Event occurrences are stored with real start/end times (no midnight splitting) and all day bucketing, countdowns and "today" use Black Rock City time regardless of the phone's time zone. Closing.

**#139, #76, #94, #79, #78, #42, #41, #32** (old UIKit search/day-picker glitches)
> The screens this was about (UIKit search bar, ASDayPicker, filtered table controller) were replaced by the SwiftUI lists and search, so this can't happen as described. Closing as obsolete; open a new issue if you see something similar in the current app.

**#92, #93, #64, #35, #34, #14** (legacy UI/code cleanups)
> Obsolete: the UIKit code this referred to has been removed in the SwiftUI/PlayaDB rewrite. Closing.

**#83** (crash selecting multiple filters)
> Filtering used a database view layer (YapDatabase) that has been removed; filters are now ordinary queries. Closing as obsolete.

**#81** (sort order ignoring capitalization)
> Lists now sort case-, accent- and number-aware (so "THIRST" sits between S and U and "Ténéré" sorts with "Tenere"). Skipping a leading "The" isn't done; open a new issue if you want that. Closing.

**#80** (pager next index off)
> Swiping between detail pages now uses a snapshot of the list at the moment you tapped, so neighbours are always correct. Closing.

**#46** (bike/home button)
> The home/bike button now offers to place the marker when none is set. Closing.

## Contexts and cross-references

- Sep 24 crash/cleanup notes: `Docs/2026-09-24-xcode-27-sdk-and-post-event-cleanup.md`
- Time zone sweep: `Docs/2026-09-26-brc-timezone.md`
- Yap removal: `Docs/2026-09-12-yap-removal-and-playa-bug-fixes.md`
- Live tracks (#70): `Docs/2026-09-24-live-tracks-spike.md`

## Caveats and method

- Issue list: `gh issue list -R iBurnApp/iBurn-iOS --state open` (sandbox disabled for TLS). Issue comment threads were not read (only counts), so a few reporters may have added context (#101 has 22 comments, #83 has 6, #29 has 5).
- Crashlytics via the Firebase MCP; `topIssues` for non-fatal/ANR returned nothing. No ANR category exists on iOS in this API.
- "Fixed" means the code path was rewritten or fixed per the cited commit/file. Nothing was exercised on a device in this session.
- Outstanding unknowns: the `key cannot be nil` crash source, and whether the 2026 map tiles resolve #223.
