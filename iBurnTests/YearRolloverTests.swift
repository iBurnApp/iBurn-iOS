//
//  YearRolloverTests.swift
//  iBurnTests
//
//  Copyright © 2026 Burning Man Earth. All rights reserved.
//

import PlayaAPI
import XCTest
@testable import iBurn

/// Guards the annual rollover. `YearSettings.plist` is the single source for the year;
/// these catch a rollover that moved some year-stamped pieces and not others. See
/// "Year Rollover Checklist" in Docs/RELEASE_CHECKLIST.md.
final class YearRolloverTests: XCTestCase {

    private var year: Int {
        get throws { try XCTUnwrap(Int(YearSettings.playaYear)) }
    }

    /// The iBurn-Data products (`iBurn<YEAR>APIData` / `Map` / `MediaFiles`) are
    /// year-named and imported in `Bundle+iBurn.swift`; they have to be this year's.
    func testBundledDataPackagesMatchYearSettings() throws {
        let year = try year
        XCTAssertEqual(Bundle.brc_bundledDataYears, [year, year, year])
    }

    func testFestivalDatesFallInTheConfiguredYear() throws {
        let year = try year
        let calendar = Calendar.burningMan
        XCTAssertEqual(calendar.component(.year, from: YearSettings.eventStart), year)
        XCTAssertEqual(calendar.component(.year, from: YearSettings.eventEnd), year)
        XCTAssertEqual(calendar.component(.year, from: YearSettings.campLocationUnlock), year)
        XCTAssertLessThan(YearSettings.campLocationUnlock, YearSettings.eventStart)
        XCTAssertLessThan(YearSettings.eventStart, YearSettings.eventEnd)
    }

    /// The embargo latches are keyed by year so a new year's build re-arms the embargo.
    /// The key text must not change within a year (2026 shipped with these exact keys).
    func testEmbargoLatchKeysAreStampedWithTheConfiguredYear() throws {
        let suiteName = "YearRolloverTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        addTeardownBlock { defaults.removePersistentDomain(forName: suiteName) }

        defaults.setEnteredEmbargoPasscode(true)
        defaults.setEnteredBurningManRegion(true)

        let year = YearSettings.playaYear
        XCTAssertTrue(defaults.bool(forKey: "kBRCEntered\(year)EmbargoPasscodeKey"))
        XCTAssertTrue(defaults.bool(forKey: "kBRCEntered\(year)BurningManRegionKey"))

        // Last year's latch is ignored.
        let lastYearSuite = "\(suiteName)-last-year"
        let lastYear = try XCTUnwrap(UserDefaults(suiteName: lastYearSuite))
        addTeardownBlock { lastYear.removePersistentDomain(forName: lastYearSuite) }
        lastYear.set(true, forKey: "kBRCEntered\(try self.year - 1)EmbargoPasscodeKey")
        XCTAssertFalse(lastYear.enteredEmbargoPasscode())
    }
}
