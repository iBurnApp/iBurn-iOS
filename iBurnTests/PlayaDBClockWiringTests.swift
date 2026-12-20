//
//  PlayaDBClockWiringTests.swift
//  iBurnTests
//
//  The Events tab was empty under the "iBurn (Mock Date)" scheme because PlayaDB's
//  time-relative queries read the wall clock. `DependencyContainer.installPlayaDBClock()`
//  points `PlayaDBClock` at `Date.present`. `ActiveEventsAndClockTests` (PlayaDB) covers that
//  queries read `PlayaDBClock`; this covers that the app wires it to the mock date.
//

import XCTest
import PlayaDB
@testable import iBurn

@MainActor
final class PlayaDBClockWiringTests: XCTestCase {

    override func tearDown() async throws {
        UserDefaults.standard.removeObject(forKey: "BRCMockDateEnabled")
        UserDefaults.standard.removeObject(forKey: "BRCMockDateValue")
        // Leave the clock the way the app installs it (Date.present with no mock is the wall clock).
        DependencyContainer.installPlayaDBClock()
        try await super.tearDown()
    }

    private func mockPresent(_ iso8601: String) throws -> Date {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: iso8601))
        UserDefaults.standard.set(true, forKey: "BRCMockDateEnabled")
        UserDefaults.standard.set(date, forKey: "BRCMockDateValue")
        return date
    }

    func testInstalledClockFollowsMockedPresent() throws {
        let mocked = try mockPresent("2026-09-01T18:00:00Z")
        DependencyContainer.installPlayaDBClock()
        XCTAssertEqual(PlayaDBClock.now(), mocked)

        // The closure reads Date.present on every call, so moving the mock date moves it.
        let later = try mockPresent("2026-09-02T18:00:00Z")
        XCTAssertEqual(PlayaDBClock.now(), later)
    }

}
