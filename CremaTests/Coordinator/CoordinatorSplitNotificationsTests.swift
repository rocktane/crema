import Testing
@testable import Crema

/// Split notifications divide the appearance by provenance: the notch draws the
/// player a click opened, the card draws what media events raise.
@MainActor
struct CoordinatorSplitNotificationsTests {

    private let track = CoordinatorHarness.playingTrack()

    @Test func aMediaEventShowsOnTheCardNotTheNotch() async {
        let h = CoordinatorHarness()
        h.nowPlayingSource.emit(track)
        #expect(await eventually { h.coordinator.state != .hidden })

        #expect(h.coordinator.layers.state(on: .reactiveBoth) == .nowPlaying(track, expanded: false))
        #expect(h.coordinator.layers.state(on: .invokedNowPlaying) == .hidden)
    }

    @Test func aClickOnTheNotchTakesTheReactiveAppearanceThere() async {
        let h = CoordinatorHarness()
        h.nowPlayingSource.emit(track)
        #expect(await eventually { h.coordinator.layers.state(on: .reactiveBoth) != .hidden })

        // The card is up, yet the notch still takes a click.
        #expect(h.coordinator.canInvoke(on: .invokedNowPlaying))
        #expect(!h.coordinator.canInvoke(on: .both))
        h.coordinator.invoke(on: .invokedNowPlaying)

        #expect(h.coordinator.layers.state(on: .invokedNowPlaying) == .nowPlaying(track, expanded: true))
        #expect(h.coordinator.layers.state(on: .reactiveBoth) == .hidden)
        #expect(!h.coordinator.canInvoke(on: .invokedNowPlaying))
    }

    @Test func aTrackChangeWithNoPointerOnTheNotchGoesToTheCard() async {
        let h = CoordinatorHarness()
        h.nowPlayingSource.emit(track)
        #expect(await eventually { h.coordinator.mediaActive })
        h.coordinator.invoke(on: .invokedNowPlaying)
        #expect(h.coordinator.layers.state(on: .invokedNowPlaying) != .hidden)

        let next = CoordinatorHarness.playingTrack(title: "Time")
        h.nowPlayingSource.emit(next)

        #expect(await eventually { h.coordinator.layers.state(on: .reactiveBoth) == .nowPlaying(next, expanded: false) })
        #expect(h.coordinator.layers.state(on: .invokedNowPlaying) == .hidden)
    }

    @Test func aTrackChangeUnderThePointerStaysOnTheNotch() async {
        let h = CoordinatorHarness()
        h.nowPlayingSource.emit(track)
        #expect(await eventually { h.coordinator.mediaActive })
        h.coordinator.invoke(on: .invokedNowPlaying)
        h.coordinator.hover(true, on: .invokedNowPlaying)

        let next = CoordinatorHarness.playingTrack(title: "Time")
        h.nowPlayingSource.emit(next)

        #expect(await eventually { h.coordinator.layers.state(on: .invokedNowPlaying) == .nowPlaying(next, expanded: true) })
        #expect(h.coordinator.layers.state(on: .reactiveBoth) == .hidden)
    }

    @Test func theHUDGoesToTheCardOnly() async {
        let h = CoordinatorHarness()
        h.hudSource.emit(SystemHUD(kind: .volume, value: 0.5))
        #expect(await eventually { h.coordinator.layers.hud != nil })

        #expect(h.coordinator.layers.state(on: .reactiveBoth) == .hud(SystemHUD(kind: .volume, value: 0.5)))
        #expect(h.coordinator.layers.state(on: .invokedNowPlaying) == .hidden)
    }
}
