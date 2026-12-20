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

    private static let mockKeys = ["BRCMockDateEnabled", "BRCMockDateValue"]
    /// A developer's own mock date in the simulator, put back after each case.
    private var savedMockDefaults: [String: Any] = [:]

    override func setUp() async throws {
        try await super.setUp()
        savedMockDefaults = [:]
        for key in Self.mockKeys {
            if let value = UserDefaults.standard.object(forKey: key) {
                savedMockDefaults[key] = value
            }
        }
    }

    override func tearDown() async throws {
        for key in Self.mockKeys {
            if let value = savedMockDefaults[key] {
                UserDefaults.standard.set(value, forKey: key)
            } else {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
        // Leave the clock the way the app installs it.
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
