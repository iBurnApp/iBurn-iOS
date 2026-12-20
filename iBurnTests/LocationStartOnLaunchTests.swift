//
//  LocationStartOnLaunchTests.swift
//  iBurnTests
//
//  Nearby read "Location unavailable" on relaunch: `CoreLocationProvider` polls
//  `BRCAppDelegate.locationManager.location`, but nothing started that manager unless
//  onboarding ran or authorization changed. `startLocationUpdatesIfAuthorized` (called at
//  launch and from `sceneDidBecomeActive`) starts it when permission is already granted.
//

import XCTest
import CoreLocation
@testable import iBurn

/// Records `startUpdatingLocation` and reports a fixed authorization status.
private final class StubLocationManager: CLLocationManager {
    var stubStatus: CLAuthorizationStatus = .notDetermined
    private(set) var startCount = 0

    override var authorizationStatus: CLAuthorizationStatus { stubStatus }
    override func startUpdatingLocation() { startCount += 1 }
}

@MainActor
final class LocationStartOnLaunchTests: XCTestCase {

    /// A fresh delegate instance, so the test host's shared delegate and its real
    /// manager are left alone.
    private func startUpdates(with status: CLAuthorizationStatus) -> Int {
        let manager = StubLocationManager()
        manager.stubStatus = status
        let delegate = BRCAppDelegate()
        delegate.locationManager = manager
        delegate.startLocationUpdatesIfAuthorized()
        return manager.startCount
    }

    func testStartsWhenAuthorizedWhenInUse() {
        XCTAssertEqual(startUpdates(with: .authorizedWhenInUse), 1)
    }

    func testStartsWhenAuthorizedAlways() {
        XCTAssertEqual(startUpdates(with: .authorizedAlways), 1)
    }

    func testDoesNotStartWithoutPermission() {
        for status: CLAuthorizationStatus in [.notDetermined, .denied, .restricted] {
            XCTAssertEqual(startUpdates(with: status), 0, "status \(status.rawValue)")
        }
    }
}
