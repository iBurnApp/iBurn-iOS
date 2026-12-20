import XCTest
import iBurn2026APIData
@testable import PlayaDB

final class PlayaYearTests: XCTestCase {

    private func writeSettings(_ settings: [String: Any]) throws -> URL {
        let data = try PropertyListSerialization.data(fromPropertyList: settings, format: .xml, options: 0)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("YearSettings-\(UUID().uuidString).plist")
        try data.write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    /// `iBurn/YearSettings.plist`, found from this file so the test runs from any checkout.
    private var repositoryYearSettingsURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // PlayaDBTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // PlayaDB
            .deletingLastPathComponent() // Packages
            .deletingLastPathComponent() // repository root
            .appendingPathComponent("iBurn/YearSettings.plist")
    }

    func testLoadsTheStringYear() throws {
        let url = try writeSettings(["PlayaYear": "2031"])
        XCTAssertEqual(PlayaYear.load(contentsOf: url), "2031")
    }

    func testAcceptsANumericYear() throws {
        let url = try writeSettings(["PlayaYear": 2031])
        XCTAssertEqual(PlayaYear.load(contentsOf: url), "2031")
    }

    func testIsNilForAMissingFileOrKey() throws {
        XCTAssertNil(PlayaYear.load(contentsOf: URL(fileURLWithPath: "/nonexistent/YearSettings.plist")))
        XCTAssertNil(PlayaYear.load(contentsOf: try writeSettings(["EventStart": Date()])))
        XCTAssertNil(PlayaYear.load(contentsOf: try writeSettings(["PlayaYear": ""])))
    }

    /// Rollover guard: the year in `YearSettings.plist` and the year of the bundled
    /// iBurn-Data package have to move together. A rollover that bumps one and not the
    /// other ships last year's data under this year's dates (or the reverse).
    func testYearSettingsMatchesTheBundledDataPackage() throws {
        let year = try XCTUnwrap(PlayaYear.load(contentsOf: repositoryYearSettingsURL))
        XCTAssertEqual(year, String(iBurn2026APIData.year))
    }
}
