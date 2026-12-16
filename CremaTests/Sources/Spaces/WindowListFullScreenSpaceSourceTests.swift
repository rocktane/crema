import AppKit
import Testing
@testable import Crema

/// The real `WindowListFullScreenSpaceSource` over injected centers and an
/// injected read: no real Spaces change, no real window list. Posting on the
/// private centers pins the subscriptions themselves: a name that stops matching
/// delivers nothing, and the bounded `next()` returns nil.
@MainActor
struct WindowListFullScreenSpaceSourceTests {
    @MainActor
    final class ReadBox {
        var displays: Set<DisplayUUID>
        private(set) var reads = 0

        init(_ displays: Set<DisplayUUID>) { self.displays = displays }

        func read() -> Set<DisplayUUID> {
            reads += 1
            return displays
        }
    }

    private static let builtIn = DisplayUUID(rawValue: "BUILT-IN")

    private func makeSource(
        _ box: ReadBox,
        workspaceCenter: NotificationCenter = NotificationCenter(),
        center: NotificationCenter = NotificationCenter()
    ) -> WindowListFullScreenSpaceSource {
        WindowListFullScreenSpaceSource(workspaceCenter: workspaceCenter, center: center, read: { box.read() })
    }

    @Test func theSeedIsARead() {
        // Launched over a full-screen space: no edge will come to correct it.
        let box = ReadBox([Self.builtIn])
        let source = makeSource(box)

        #expect(source.fullScreenDisplays == [Self.builtIn])
        #expect(box.reads == 1)
        withExtendedLifetime(source) {}
    }

    @Test func aSpacesChangeReReadsAndEmitsWhatItRead() async {
        let box = ReadBox([])
        let workspaceCenter = NotificationCenter()
        let source = makeSource(box, workspaceCenter: workspaceCenter)
        let updates = BoundedStreamIterator(source.updates)

        box.displays = [Self.builtIn]
        workspaceCenter.post(name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)

        #expect(await updates.next() == [Self.builtIn], "the Spaces change produced no reading")
        #expect(source.fullScreenDisplays == [Self.builtIn])
        #expect(box.reads == 2)
        withExtendedLifetime(source) {}
    }

    @Test func aScreenParametersChangeReReads() async {
        // A display moving changes the bounds a backdrop is matched against.
        let box = ReadBox([Self.builtIn])
        let center = NotificationCenter()
        let source = makeSource(box, center: center)
        let updates = BoundedStreamIterator(source.updates)

        box.displays = []
        center.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)

        #expect(await updates.next()?.isEmpty == true, "the screen-parameters change produced no reading")
        #expect(source.fullScreenDisplays.isEmpty)
        withExtendedLifetime(source) {}
    }
}
