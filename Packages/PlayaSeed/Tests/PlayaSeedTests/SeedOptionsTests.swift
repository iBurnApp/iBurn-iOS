import XCTest
@testable import playa_seed

final class SeedOptionsTests: XCTestCase {

    /// A fake checkout holding only `iBurn/YearSettings.plist`. Its year is deliberately
    /// not a real season, to prove the default comes from the plist and not a literal.
    private var root = ""

    override func setUpWithError() throws {
        let rootURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("iburn-fixture-\(UUID().uuidString)")
            .standardizedFileURL
        try writeYearSettings(["PlayaYear": "2031"], under: rootURL)
        addTeardownBlock { try? FileManager.default.removeItem(at: rootURL) }
        root = rootURL.path
    }

    private func writeYearSettings(_ settings: [String: Any], under rootURL: URL) throws {
        let url = SeedOptions.yearSettingsURL(repositoryRoot: rootURL)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try PropertyListSerialization.data(fromPropertyList: settings, format: .xml, options: 0).write(to: url)
    }

    private func parse(_ arguments: [String]) throws -> SeedOptions {
        try XCTUnwrap(try SeedOptions.parse(["--repo-root", root] + arguments))
    }

    func testDefaultsDeriveEveryPathFromTheRepositoryRoot() throws {
        let options = try parse([])

        XCTAssertEqual(options.year, 2031)
        XCTAssertEqual(options.dataRoot.path, "\(root)/Submodules/iBurn-Data/data/2031")
        XCTAssertEqual(options.apiDataDirectory.path, "\(root)/Submodules/iBurn-Data/data/2031/APIData/APIData.bundle")
        XCTAssertEqual(options.mediaDirectory.path, "\(root)/Submodules/iBurn-Data/data/2031/MediaFiles/MediaFiles.bundle")
        // One seed per app target — the phone and the watch each restore from their
        // own bundle.
        XCTAssertEqual(options.outputs.map(\.path), [
            "\(root)/iBurn/PlayaDB-2031.zip",
            "\(root)/iBurnWatch/PlayaDB-2031.zip",
        ])
        XCTAssertFalse(options.fetchMedia)
        XCTAssertFalse(options.skipColors)
    }

    func testYearFlagMovesDataAndOutputPathsTogether() throws {
        let options = try parse(["--year", "2027"])

        XCTAssertEqual(options.year, 2027)
        XCTAssertEqual(options.dataRoot.path, "\(root)/Submodules/iBurn-Data/data/2027")
        XCTAssertEqual(options.outputs.map(\.path), [
            "\(root)/iBurn/PlayaDB-2027.zip",
            "\(root)/iBurnWatch/PlayaDB-2027.zip",
        ])
    }

    func testExplicitPathsOverrideTheYearDerivedDefaults() throws {
        let options = try parse([
            "--year", "2027",
            "--data-root", "/data/elsewhere",
            "--output", "/out/seed.zip",
        ])

        XCTAssertEqual(options.dataRoot.path, "/data/elsewhere")
        XCTAssertEqual(options.mediaDirectory.path, "/data/elsewhere/MediaFiles/MediaFiles.bundle")
        XCTAssertEqual(options.outputs.map(\.path), ["/out/seed.zip"])
    }

    func testOutputIsRepeatable() throws {
        let options = try parse(["--output", "/out/a.zip", "--output", "/out/b.zip"])

        XCTAssertEqual(options.outputs.map(\.path), ["/out/a.zip", "/out/b.zip"])
    }

    func testBooleanFlags() throws {
        let options = try parse(["--fetch-media", "--skip-colors"])

        XCTAssertTrue(options.fetchMedia)
        XCTAssertTrue(options.skipColors)
    }

    func testHelpReturnsNoOptions() throws {
        XCTAssertNil(try SeedOptions.parse(["--help"]))
        XCTAssertNil(try SeedOptions.parse(["-h"]))
    }

    func testUnknownArgumentIsRejected() {
        XCTAssertThrowsError(try SeedOptions.parse(["--nope"]))
    }

    func testFlagMissingItsValueIsRejected() {
        XCTAssertThrowsError(try SeedOptions.parse(["--year"]))
        XCTAssertThrowsError(try SeedOptions.parse(["--output"]))
    }

    func testMissingYearSettingsWithoutAYearFlagIsRejected() throws {
        let empty = FileManager.default.temporaryDirectory
            .appendingPathComponent("iburn-empty-\(UUID().uuidString)").path
        XCTAssertThrowsError(try SeedOptions.parse(["--repo-root", empty]))
        // An explicit --year doesn't need the plist.
        XCTAssertEqual(try SeedOptions.parse(["--repo-root", empty, "--year", "2027"])?.year, 2027)
    }

    /// The real checkout's plist parses, so a bare `playa-seed` run builds the app's year.
    func testRepositoryYearSettingsProvidesTheDefaultYear() throws {
        let repositoryRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // PlayaSeedTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // PlayaSeed
            .deletingLastPathComponent() // Packages
            .deletingLastPathComponent() // repository root
        let year = try XCTUnwrap(SeedOptions.yearSettingsYear(repositoryRoot: repositoryRoot))
        XCTAssertEqual(try SeedOptions.parse(["--repo-root", repositoryRoot.path])?.year, year)
    }

    func testImplausibleYearIsRejected() {
        XCTAssertThrowsError(try SeedOptions.parse(["--year", "not-a-year"]))
        XCTAssertThrowsError(try SeedOptions.parse(["--year", "1999"]))
    }

    func testImplausiblePlistYearIsRejectedLikeTheFlag() throws {
        for bad in ["27", "1999", "3000", "twenty"] {
            let rootURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("iburn-bad-year-\(UUID().uuidString)")
            try writeYearSettings(["PlayaYear": bad], under: rootURL)
            addTeardownBlock { try? FileManager.default.removeItem(at: rootURL) }

            XCTAssertThrowsError(try SeedOptions.parse(["--repo-root", rootURL.path]), bad) { error in
                XCTAssertEqual(error.localizedDescription, "Invalid year: \(bad)")
            }
            XCTAssertNil(SeedOptions.yearSettingsYear(repositoryRoot: rootURL), bad)
            // An explicit, valid --year still wins over a bad plist.
            XCTAssertEqual(try SeedOptions.parse(["--repo-root", rootURL.path, "--year", "2027"])?.year, 2027)
        }
    }
}
