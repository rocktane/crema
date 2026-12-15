import SwiftUI

/// The notch surface outline. The top corners curve OUTWARD: the top edge spans
/// the whole rect and each side bends down into the body `topRadius` in, so the
/// surface reads as the menu bar's black edge flowing into the cutout rather than
/// a box laid over it. The base rounds off with `bottomRadius`, wider than the
/// top, the "liquid dripping from the hardware" look. The body is therefore
/// `topRadius` narrower than the rect on each side; content keeps clear of it
/// (`NotchView.contentInset`). Radii are clamped so they never exceed the rect.
struct NotchShape: Shape {
    var topRadius: CGFloat
    var bottomRadius: CGFloat

    /// Interpolate the radii when the surface morphs between its layouts.
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topRadius, bottomRadius) }
        set {
            topRadius = newValue.first
            bottomRadius = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let top = min(max(0, topRadius), rect.width / 4, rect.height / 2)
        let bodyWidth = rect.width - 2 * top
        let bottom = min(max(0, bottomRadius), bodyWidth / 2, rect.height - top)
        let left = rect.minX + top
        let right = rect.maxX - top

        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: left, y: rect.minY + top),
            control: CGPoint(x: left, y: rect.minY)
        )
        path.addLine(to: CGPoint(x: left, y: rect.maxY - bottom))
        path.addQuadCurve(
            to: CGPoint(x: left + bottom, y: rect.maxY),
            control: CGPoint(x: left, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: right - bottom, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: right, y: rect.maxY - bottom),
            control: CGPoint(x: right, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: right, y: rect.minY + top))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control: CGPoint(x: right, y: rect.minY)
        )
        path.closeSubpath()
        return path
    }
}
