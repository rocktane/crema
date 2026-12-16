import AppKit

/// The default web browser as Launch Services names it: the app
/// `NSWorkspace.urlForApplication(toOpen:)` would open an https URL with
/// (Apple, "urlForApplication(toOpen:)": "the URL of the default app that
/// would be opened"). Asked on every read, never cached: the user can change
/// the default browser while Crema runs, and the filter must follow.
struct WorkspaceDefaultBrowserSource: DefaultBrowserSource {
    private static let probeURL = URL(string: "https://example.com")

    func defaultBrowserBundleID() -> String? {
        guard let probeURL = Self.probeURL,
              let appURL = NSWorkspace.shared.urlForApplication(toOpen: probeURL)
        else { return nil }
        return Bundle(url: appURL)?.bundleIdentifier
    }
}
