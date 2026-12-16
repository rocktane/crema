import AppKit

/// Real full-screen source: the window list for the truth
/// (`FullScreenBackdropTranslation`), two edges for the latency. A Spaces change
/// (`NSWorkspace.activeSpaceDidChangeNotification`, "posted when a Spaces change
/// occurs", posted on the workspace's own center) covers entering and leaving full
/// screen and an app quitting out of it; a screen-parameters change covers a
/// display arriving, leaving or moving, which changes the bounds a backdrop is
/// matched against. Each edge re-reads and emits WHAT IT READ.
///
/// The read is a synchronous window-server call that Apple calls "relatively
/// expensive" for system windows (`CGWindowListCopyWindowInfo`), so it runs on
/// edges only, never on a poll. No settle re-read: the probe found the list
/// already settled when the Spaces change arrived (rationale on the translation).
@MainActor
final class WindowListFullScreenSpaceSource: FullScreenSpaceSource {
    let updates: AsyncStream<Set<DisplayUUID>>
    private(set) var fullScreenDisplays: Set<DisplayUUID>

    private let continuation: AsyncStream<Set<DisplayUUID>>.Continuation
    private let read: @MainActor () -> Set<DisplayUUID>
    private nonisolated let workspaceCenter: NotificationCenter
    private nonisolated let center: NotificationCenter
    // nonisolated(unsafe): written only while `init` runs and read only in
    // `deinit`, after every other access has ended; removeObserver is thread-safe.
    private nonisolated(unsafe) var observers: [NSObjectProtocol] = []

    /// The defaults are the production centers and the production read, so the
    /// app's construction carries no argument that could aim it elsewhere; a test
    /// injects private centers and a read, and drives the real subscriptions by
    /// posting on them.
    init(
        workspaceCenter: NotificationCenter = NSWorkspace.shared.notificationCenter,
        center: NotificationCenter = .default,
        read: (@MainActor () -> Set<DisplayUUID>)? = nil
    ) {
        self.workspaceCenter = workspaceCenter
        self.center = center
        let reader = read ?? Self.readWindowList
        self.read = reader
        fullScreenDisplays = reader()

        var cont: AsyncStream<Set<DisplayUUID>>.Continuation!
        updates = AsyncStream { cont = $0 }
        continuation = cont

        let edges: [(NotificationCenter, Notification.Name)] = [
            (workspaceCenter, NSWorkspace.activeSpaceDidChangeNotification),
            (center, NSApplication.didChangeScreenParametersNotification),
        ]
        observers = edges.map { observedCenter, name in
            observedCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                // Delivered on the main queue, so the MainActor is the current
                // executor: assumed rather than hopped, so two edges cannot
                // reorder (docs/DECISIONS.md: assumed-isolation-is-measured).
                MainActor.assumeIsolated { self?.handleEdge() }
            }
        }
    }

    deinit {
        for observer in observers {
            workspaceCenter.removeObserver(observer)
            center.removeObserver(observer)
        }
        continuation.finish()
    }

    private func handleEdge() {
        let displays = read()
        fullScreenDisplays = displays
        continuation.yield(displays)
    }

    private static func readWindowList() -> Set<DisplayUUID> {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]
        return FullScreenBackdropTranslation.displays(in: list, among: ScreenTranslation.fullScreenCandidateDisplays())
    }
}
