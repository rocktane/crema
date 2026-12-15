import Testing
@testable import Crema

/// What a finished hover leaves behind: the exit linger the appearance keeps
/// until a real event replaces it. A refinement — artwork or a duration landing
/// a beat later — restarts the tuck timer through the plain path, and restarting
/// it from the full linger hands the graze back the whole 3 s it has just given
/// up, so the surface outstays its own rule for as long as content keeps
/// trickling in.
///
/// Driven by the injectable clock; the test never really sleeps. The assertions
/// read the clock's PARK RECORD rather than `delays.last`, because the hover
/// exit's own park carries the same number the correct restart does.
@MainActor
struct CoordinatorHoverExitTailTests {

    private let track = CoordinatorHarness.playingTrack()
    private let linger = Coordinator.defaultNowPlayingLinger

    /// A visible compact appearance whose linger has parked — cancellations and
    /// advances below are deterministic only against a parked sleep.
    private func appeared(_ h: CoordinatorHarness) async {
        h.nowPlayingSource.emit(track)
        #expect(await eventually { h.coordinator.state == .nowPlaying(track, expanded: false) })
        await h.clock.waitForSleep(delay: linger)
    }

    /// The same track with artwork filled in: a refinement, never an event.
    private func refined() -> NowPlaying {
        var copy = track
        copy.artworkData = [1, 2, 3]
        return copy
    }

    @Test func aRefinementAfterHoverOutDoesNotStretchTheShortTail() async {
        let h = CoordinatorHarness()
        await appeared(h)

        h.coordinator.hover(true, on: .both)    // holds the appearance, cancels the linger
        h.coordinator.hover(false, on: .both)   // the exit buys defaultHoverExitLinger, not a full one
        await h.clock.waitForSleep(delay: Coordinator.defaultHoverExitLinger)

        let withArtwork = refined()
        h.nowPlayingSource.emit(withArtwork)
        #expect(await eventually { h.coordinator.state == .nowPlaying(withArtwork, expanded: true) })

        #expect(await eventually { h.clock.delays.count == 3 })
        #expect(h.clock.delays == [linger, Coordinator.defaultHoverExitLinger, Coordinator.defaultHoverExitLinger])

        h.clock.advance(delay: Coordinator.defaultHoverExitLinger)
        #expect(await eventually { h.coordinator.state == .hidden })
    }

    @Test func aMediaEventAfterHoverOutStillEarnsTheFullLinger() async {
        // The control: the cap belongs to the tail a hover left, not to the
        // appearance for the rest of its life. A track change is news and re-arms
        // the whole duration — capping that too would make every appearance
        // following a graze a short one.
        let h = CoordinatorHarness()
        await appeared(h)

        h.coordinator.hover(true, on: .both)
        h.coordinator.hover(false, on: .both)
        await h.clock.waitForSleep(delay: Coordinator.defaultHoverExitLinger)

        let next = CoordinatorHarness.playingTrack(title: "Time")
        h.nowPlayingSource.emit(next)
        #expect(await eventually { h.coordinator.state == .nowPlaying(next, expanded: false) })

        #expect(await eventually { h.clock.delays.count == 3 })
        #expect(h.clock.delays == [linger, Coordinator.defaultHoverExitLinger, linger])

        h.clock.advance(delay: linger)
        #expect(await eventually { h.coordinator.state == .hidden })
    }

    @Test func anInvokedAppearanceLeavesOnTheExitLingerThroughARefinement() async {
        // The invoked appearance's long tail covers a pointer that never comes
        // in; once the pointer has come and gone, the exit linger is what it
        // owes, and a refinement must not hand the long tail back.
        let h = CoordinatorHarness()
        await appeared(h)
        h.clock.advance(delay: linger)
        #expect(await eventually { h.coordinator.state == .hidden })

        h.coordinator.invoke()
        #expect(h.coordinator.state == .nowPlaying(track, expanded: true))
        await h.clock.waitForSleep(delay: Coordinator.defaultInvokedLinger)

        h.coordinator.hover(true, on: .both)
        h.coordinator.hover(false, on: .both)
        await h.clock.waitForSleep(delay: Coordinator.defaultHoverExitLinger)

        let withArtwork = refined()
        h.nowPlayingSource.emit(withArtwork)
        #expect(await eventually { h.coordinator.nowPlaying == withArtwork })

        #expect(await eventually { h.clock.delays.count == 4 })
        #expect(h.clock.delays.last == Coordinator.defaultHoverExitLinger)
        h.clock.advance(delay: Coordinator.defaultHoverExitLinger)
        #expect(await eventually { h.coordinator.state == .hidden })
    }
}
