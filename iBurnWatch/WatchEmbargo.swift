//
//  WatchEmbargo.swift
//  iBurnWatch
//
//  Created by Claude Code on 8/12/26.
//  Copyright © 2026 Burning Man Earth. All rights reserved.
//

import CoreLocation
import Foundation
import PlayaDB

/// The watch's view of the BMorg location embargo.
///
/// The seeded database ships full GPS for every camp and art piece — the watch
/// has no over-the-air update path, so stripping coordinates from the seed would
/// leave watch users location-less all season. Instead every surface that could
/// reveal a coordinate (list distances, Nearby, Navigate, favourite ordering)
/// asks here first.
///
/// The verdict is the shared `LocationEmbargo` rule — nothing is decided here,
/// this type only sources the three inputs. A tier unlocks when one of these
/// holds:
///
/// 1. **Passcode**, entered on the paired phone and latched into `UserDefaults`
///    by `PeerSyncManager` (see `iBurnWatchApp`). The watch has no passcode UI
///    of its own. The single bypass, for every tier.
/// 2. **The tier's date**, read from the same `YearSettings.plist` the phone
///    uses (a shared resource of both app targets) and evaluated live on every
///    call — on its own for the camp tier, and paired with a GPS fix inside the
///    Burning Man region for the art tier.
///
/// For art, the date on its own is explicitly not enough: the watch clock is
/// user-settable, so a date-only gate is defeated by moving Date & Time forward.
/// A visit to Black Rock City is not forgeable that way, so the region half is
/// the part that is persisted (`regionSeenDefaultsKey`) — once seen, always
/// seen, which is what keeps the unlock stable when GPS drops out mid-event.
/// The accepted cost: a watch that never gets a playa fix and never hears from a
/// phone shows no art placement all season. Camp addresses were relaxed to a
/// date-only unlock on 2026-08-22 so the week-early release works before travel.
///
/// Fails closed: a missing or unreadable `YearSettings.plist` embargoes
/// everything rather than guessing.
enum WatchEmbargo {

    /// The festival year from `YearSettings.plist`, stamped into both latch keys so
    /// a new year's build re-arms the embargo, the same as the phone's
    /// `kBRCEntered<YEAR>…` keys. Without it a watch unlocked by last year's phone,
    /// or by last year's trip to the playa, would show this year's placement early.
    /// A missing plist leaves `embargo` nil too, which already hides everything.
    private static let year = PlayaYear.load(in: .main) ?? "unknown"

    /// `UserDefaults` key latched when the paired phone reports it is unlocked.
    static let phoneUnlockedDefaultsKey = "embargoUnlockedFromPhone-\(year)"

    /// `UserDefaults` key latched the first time this watch takes a fix inside
    /// the Burning Man region.
    static let regionSeenDefaultsKey = "embargoRegionSeen-\(year)"

    private static let embargo: LocationEmbargo? = EmbargoSchedule.load(in: .main)
        .map(LocationEmbargo.init(schedule:))

    private static let region: EmbargoRegion? = EmbargoRegion.load(in: .main)

    /// Records that the paired phone has the embargo unlocked. Idempotent, and
    /// never clears — the phone only ever reports `true`.
    static func setUnlockedFromPhone() {
        guard !isUnlockedFromPhone else { return }
        UserDefaults.standard.set(true, forKey: phoneUnlockedDefaultsKey)
        NotificationCenter.default.post(name: .embargoDidUnlock, object: nil)
    }

    static var isUnlockedFromPhone: Bool {
        UserDefaults.standard.bool(forKey: phoneUnlockedDefaultsKey)
    }

    static var hasSeenBurningManRegion: Bool {
        UserDefaults.standard.bool(forKey: regionSeenDefaultsKey)
    }

    /// Every location fix the watch takes passes through here (see
    /// `LocationService`); the first one on the playa latches the region half of
    /// the art tier's rule. It unlocks nothing by itself — the tier's date still
    /// has to arrive — so this can run years before the event with no effect.
    static func noteLocationFix(_ location: CLLocation) {
        guard !hasSeenBurningManRegion,
              LocationEmbargo.isInRegion(location: location, region: region)
        else { return }
        UserDefaults.standard.set(true, forKey: regionSeenDefaultsKey)
        NotificationCenter.default.post(name: .embargoDidUnlock, object: nil)
    }

    static func canShowLocations(tier: EmbargoTier, now: Date = Date()) -> Bool {
        guard let embargo else { return tier == .unrestricted }
        return embargo.canShowLocations(
            tier: tier,
            now: now,
            passcodeUnlocked: isUnlockedFromPhone,
            inRegion: hasSeenBurningManRegion
        )
    }

    static var canShowCampLocations: Bool { canShowLocations(tier: .camp) }

    static var canShowArtLocations: Bool { canShowLocations(tier: .art) }

    /// The tier verdicts as of the last `refreshUnlockState()`.
    ///
    /// Every verdict above is computed live, so nothing on the watch caches an
    /// embargo answer — but the screens that hold rows in `@State`
    /// (`NearbyScreen`, `FavoritesScreen`) only recompute when something tells
    /// them to, and until 2026-08-22 the only things that could change a verdict
    /// were latches with a notification attached. The camp tier is now date-only,
    /// so the clock alone can unlock it while the app sits on the wrist. This is
    /// the phone's `EmbargoUnlockScheduler` in miniature: one snapshot, compared
    /// on wake.
    private static var lastKnownState: (camp: Bool, art: Bool)?

    /// Re-evaluates the tiers and posts `.embargoDidUnlock` if one just opened.
    /// Called on every `.active` scene phase (see `iBurnWatchApp`) — a watch app
    /// is woken far more often than it is launched, so this is where a date
    /// rollover gets noticed. No timer: watchOS suspends the app between
    /// glances, so an armed timer would rarely be the thing that fires.
    /// - Returns: whether it posted.
    @discardableResult
    static func refreshUnlockState() -> Bool {
        let state = (camp: canShowCampLocations, art: canShowArtLocations)
        defer { lastKnownState = state }
        guard let previous = lastKnownState else { return false }
        guard (state.camp && !previous.camp) || (state.art && !previous.art) else { return false }
        NotificationCenter.default.post(name: .embargoDidUnlock, object: nil)
        return true
    }

    /// Whether this object's coordinates may be shown at all.
    static func canShowLocation(for object: any DataObject) -> Bool {
        canShowLocations(tier: object.embargoTier)
    }

    /// Distance from `userLocation`, or `nil` when the object is embargoed,
    /// placeless, or there is no fix. The single funnel every distance label on
    /// the watch goes through.
    static func distance(
        for object: any DataObject,
        from userLocation: CLLocation?
    ) -> CLLocationDistance? {
        guard canShowLocation(for: object),
              let userLocation,
              let objectLocation = object.location
        else { return nil }
        return objectLocation.distance(from: userLocation)
    }
}
