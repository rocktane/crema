import CoreGraphics
import Testing
@testable import Crema

/// The expanded band's content must fit every scale mode of a notched display:
/// the physical cutout is constant, so the slit in points shrinks with the
/// logical resolution — a block sized against the default mode silently
/// overflows the padding on the narrower ones.
@MainActor
struct NotchWidthBudgetTests {

    /// The 14" MBP's narrowest scaled mode ("larger text", 1024×665): the
    /// default mode's 185 pt slit scales to 185 × 1024/1512 ≈ 125.3 pt.
    private let narrowest = ScreenGeometry(
        frame: CGRect(x: 0, y: 0, width: 1024, height: 665),
        safeTop: 21.7,
        auxLeft: 449.35,
        auxRight: 449.35
    )

    private let track = CoordinatorHarness.playingTrack()

    /// The personal fork adds 40 pt per side before snapping to pixels.
    /// The flared corners consume 19 pt per side inside that frame.
    private var bodyWidth: CGFloat {
        let surface = NotchStyle().frame(for: .nowPlaying(track, expanded: true), on: narrowest)
        return surface.width - 2 * NotchView.shape(for: .expanded).topRadius
    }

    @Test func transportFitsTheExpandedBandAtTheNarrowestScaleMode() {
        let transport = 3 * NotchMetrics.controlsHeight + 2 * NotchMetrics.controlsSpacing
        #expect(transport <= bodyWidth)
    }

    @Test(arguments: ArtworkSize.allCases)
    func theTitleColumnKeepsItsFloorAtTheNarrowestScaleMode(size: ArtworkSize) {
        let content = bodyWidth - 2 * NotchMetrics.expandedPaddingHorizontal
        let cover = size.expandedSide(standard: NotchMetrics.expandedArtworkSide)
        #expect(content - cover - NotchMetrics.expandedGap >= 55)
    }

    @Test func longPlaybackKeepsBothTimesAndAUsableTrack() {
        let row = bodyWidth - 2 * NotchMetrics.scrubberPaddingHorizontal
        // A 46 pt budget per label includes a second hour digit.
        let available = row - 2 * ScrubberRow.hourLabelGap - ScrubberRow.minimumTrackWidth
        #expect(available >= 2 * 46 * 0.9)
    }
}
