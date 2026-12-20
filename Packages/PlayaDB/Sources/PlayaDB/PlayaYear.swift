import Foundation

/// Reads the festival year (`PlayaYear`) out of a `YearSettings`-shaped plist.
///
/// `iBurn/YearSettings.plist` is the one place the year is written down. The iOS app
/// reads it through `YearSettings`, which lives in the app target; this is the same
/// read for code that can't see that type: the watch app and the `playa-seed` tool.
public enum PlayaYear {

    /// Plist key, matching `iBurn/YearSettings.plist`.
    public static let plistKey = "PlayaYear"

    /// The year in the `YearSettings` plist in `bundle`, e.g. `"2026"`. `nil` when the
    /// resource is missing or has no readable `PlayaYear`.
    public static func load(plistNamed name: String = "YearSettings", in bundle: Bundle) -> String? {
        guard let url = bundle.url(forResource: name, withExtension: "plist") else { return nil }
        return load(contentsOf: url)
    }

    public static func load(contentsOf url: URL) -> String? {
        guard let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil),
              let settings = plist as? [String: Any]
        else { return nil }
        // Stored as a string today; accept a number too so a hand edit can't break it.
        switch settings[plistKey] {
        case let year as String where !year.isEmpty:
            return year
        case let year as Int:
            return String(year)
        default:
            return nil
        }
    }
}
