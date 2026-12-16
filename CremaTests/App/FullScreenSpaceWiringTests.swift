import CoreGraphics
import Testing
@testable import Crema

/// The composition root's join between the full-screen source and the frame
/// pass. Each half is pinned on its own; this pins that the app connects them,
/// seed first.
@MainActor
struct FullScreenSpaceWiringTests {
    private static let screen = ScreenDescription(
        id: DisplayUUID(rawValue: "A"),
        name: "Built-in Retina Display",
        geometry: ScreenGeometry(frame: CGRect(x: 0, y: 0, width: 1000, height: 600)),
        isInternal: true
    )

    @Test func theSeedReachesTheFramePassAndTheStreamFollows() async {
        let base = CoordinatorHarness()
        let store = EphemeralDefaults()
        let preferences = Preferences(defaults: store.defaults)
        let recorder = PanelRecorder()
        let manager = WindowManager(coordinator: base.coordinator, preferences: preferences) { screen, surface, _ in
            recorder.make(screen, surface)
        }
        manager.start()
        manager.updateScreens([Self.screen])
        let source = MockFullScreenSpaceSource(fullScreen: [Self.screen.id])

        // Launched over a full-screen space: the seed alone, synchronously.
        let task = AppCore.wireFullScreenSpaces(source: source, into: manager)
        #expect(recorder.panel(for: Self.screen.id)?.showsNowPlayingStates.last == false)

        source.set([])
        #expect(await eventually { recorder.panel(for: Self.screen.id)?.showsNowPlayingStates.last == true })

        source.set([Self.screen.id])
        #expect(await eventually { recorder.panel(for: Self.screen.id)?.showsNowPlayingStates.last == false })

        task.cancel()
        withExtendedLifetime(store) {}
    }
}
