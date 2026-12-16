@testable import Crema

/// Test double for the default-browser border: the test says which app the
/// system opens web links with, including none.
struct MockDefaultBrowserSource: DefaultBrowserSource {
    var bundleID: String?

    func defaultBrowserBundleID() -> String? {
        bundleID
    }
}
