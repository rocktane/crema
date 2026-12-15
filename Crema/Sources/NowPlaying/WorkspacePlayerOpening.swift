import AppKit

struct WorkspacePlayerOpening: PlayerOpening {
    func openRunningPlayer(bundleID: String) {
        // Only reopen a running player's own bundle. A now-playing payload
        // cannot supply a URL or select an arbitrary file to open.
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .first(where: { $0.activationPolicy == .regular && !$0.isTerminated }),
            let url = app.bundleURL else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init(), completionHandler: nil)
    }
}
