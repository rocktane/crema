import SwiftUI
import Testing
@testable import Crema

@MainActor
struct ArtworkSizeTests {
    @Test(arguments: [22, 24, 28, 32, 38, 44])
    func liveElementsClearTheCameraAndTheOutline(height: CGFloat) {
        let slit: CGFloat = 185
        let width = slit + 2 * NotchMetrics.liveActivityWing
        let rect = CGRect(x: 0, y: 0, width: width, height: height)
        let path = NotchView.shape(for: .empty).path(in: rect)
        let slot = NotchMetrics.liveContentWidth(totalWidth: width, slitWidth: slit)
        let offset = slit / 2 + NotchMetrics.cameraGap + slot / 2
        let side = ArtworkSize.liveSide(height: height, availableWidth: slot)
        let cover = CGRect(x: rect.midX - offset - side / 2, y: rect.midY - side / 2, width: side, height: side)
        #expect(cover.maxX < rect.midX - slit / 2)
        checkCorners(cover, in: path)
        let bars = WaveformGlyph.Configuration.standard
        let span = CGFloat(bars.barCount) * bars.barWidth + CGFloat(bars.barCount - 1) * bars.barSpacing
        let wave = CGRect(x: rect.midX + offset - span / 2, y: rect.midY - bars.peakHeight / 2, width: span, height: bars.peakHeight)
        #expect(wave.minX > rect.midX + slit / 2)
        checkCorners(wave, in: path)
    }

    private func checkCorners(_ rect: CGRect, in path: Path) {
        for x in [rect.minX, rect.maxX] {
            for y in [rect.minY, rect.maxY] {
                #expect(path.contains(CGPoint(x: x, y: y)))
            }
        }
    }

    @Test func theClosedCoverKeepsMediumWhileTheOpenPlayerGrows() {
        #expect(ArtworkSize.liveSide(height: 32, availableWidth: 30) == 24)
        #expect(ArtworkSize.large.expandedSide(standard: NotchMetrics.expandedArtworkSide) == 56)
        #expect(ArtworkSize.large.expandedSide(standard: CardMetrics.expandedArtworkSide) == 64)
        let sizes = SurfaceStateSizes(compact: CardMetrics.compact, expanded: CardMetrics.expanded, hud: .zero)
        let fitted = ArtworkSize.medium.fitting(sizes, standard: CardMetrics.expandedArtworkSide)
        #expect(fitted.expanded.height == 121)
        #expect(fitted.compact == sizes.compact)
        #expect(ArtworkSize.large.fitting(sizes, standard: CardMetrics.expandedArtworkSide) == sizes)
    }

    @Test func playerSizesRespectTheRowBudget() {
        for side in [NotchMetrics.compactArtworkSide, NotchMetrics.expandedArtworkSide,
                     CardMetrics.compactArtworkSide, CardMetrics.expandedArtworkSide] {
            #expect(ArtworkSize.medium.side(standard: side) == side)
            #expect(ArtworkSize.small.side(standard: side) < side)
            #expect(ArtworkSize.large.side(standard: side) > side)
        }
        #expect(ArtworkSize.large.side(standard: NotchMetrics.compactArtworkSide) < NotchMetrics.compactDrop)
        #expect(ArtworkSize.large.side(standard: CardMetrics.compactArtworkSide) < CardMetrics.compact.height)
    }
}
