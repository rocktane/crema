/// Capability: which app the system opens web links with, by bundle ID.
///
/// The browser filter's fixed list can never name every browser; the one the
/// user browses with is the one whose autoplay videos they meet, and the system
/// already knows it. Only the bundle ID crosses this line. `nil` is an answer
/// (no handler, an unreadable bundle): the filter falls back to its list alone.
protocol DefaultBrowserSource: Sendable {
    func defaultBrowserBundleID() -> String?
}
