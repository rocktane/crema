import CoreGraphics

enum ArtworkSize: String, CaseIterable {
    case small, medium, large

    func side(standard: CGFloat) -> CGFloat {
        switch self {
        case .small: standard - 8
        case .medium: standard
        case .large: standard + 8
        }
    }

    /// The fixed window reserves the largest header. Smaller covers keep
    /// enough room for both lines of text without pushing the scrubber down.
    func expandedSide(standard: CGFloat) -> CGFloat {
        self == .large ? standard + 20 : side(standard: standard)
    }

    func headerHeight(standard: CGFloat) -> CGFloat {
        max(standard, expandedSide(standard: standard))
    }

    func fitting(_ sizes: SurfaceStateSizes, standard: CGFloat) -> SurfaceStateSizes {
        var result = sizes
        result.expanded.height -= Self.large.headerHeight(standard: standard) - headerHeight(standard: standard)
        return result
    }

    /// The closed notch always uses the original medium size.
    static func liveSide(height: CGFloat, availableWidth: CGFloat) -> CGFloat {
        let scale = min(height, availableWidth / 0.875)
        return max(0, min((scale * 0.75).rounded(), height - 4, availableWidth))
    }
}
