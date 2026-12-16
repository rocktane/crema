@testable import Crema

/// Test double for the full-screen source. `set(_:)` updates the synchronous read
/// and then emits, in that order, as the real source re-reads before it yields.
/// No clock of any kind: every transition is the test's.
@MainActor
final class MockFullScreenSpaceSource: FullScreenSpaceSource {
    let updates: AsyncStream<Set<DisplayUUID>>
    private(set) var fullScreenDisplays: Set<DisplayUUID>

    private let continuation: AsyncStream<Set<DisplayUUID>>.Continuation

    init(fullScreen: Set<DisplayUUID> = []) {
        fullScreenDisplays = fullScreen
        var continuation: AsyncStream<Set<DisplayUUID>>.Continuation!
        updates = AsyncStream { continuation = $0 }
        self.continuation = continuation
    }

    func set(_ displays: Set<DisplayUUID>) {
        fullScreenDisplays = displays
        continuation.yield(displays)
    }
}
