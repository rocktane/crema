import Testing
@testable import Crema

@MainActor
struct PlayerClickTests {
    private final class PlayerSpy: PlayerOpening {
        var requests: [String] = []
        func openRunningPlayer(bundleID: String) {
            requests.append(bundleID)
        }
    }

    @Test func clicksUseOnlyTheSelectedActionAndCurrentSource() async throws {
        let harness = CoordinatorHarness()
        let player = PlayerSpy()
        let coordinator = harness.coordinator
        coordinator.playerOpening = player
        var opened = 0
        coordinator.openPlayerSettings = { opened += 1 }
        coordinator.playerClicked(.player)
        #expect(player.requests.isEmpty)

        var track = CoordinatorHarness.playingTrack()
        track.sourceBundleID = "test.player"
        harness.nowPlayingSource.emit(track)
        try #require(await eventually { coordinator.nowPlaying?.sourceBundleID == "test.player" })
        coordinator.playerClicked(.doNothing)
        #expect(opened == 0)
        #expect(player.requests.isEmpty)
        coordinator.playerClicked(.settings)
        #expect(opened == 1)
        #expect(player.requests.isEmpty)
        coordinator.playerClicked(.player)
        #expect(player.requests == ["test.player"])
        #expect(opened == 1)
    }
}
