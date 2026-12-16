import SwiftUI

/// A HUD can briefly cover the card. Keep the artwork there until the
/// underlying notification ends so the HUD's morph never reveals a second copy.
enum NotchHandoff: Equatable {
    case inactive, wings, card

    init(appearance: PresentationLayers.Appearance?, mediaActive: Bool) {
        if let appearance {
            self = appearance.invoked ? .inactive : .card
        } else {
            self = mediaActive ? .wings : .inactive
        }
    }
}

extension SurfaceAnimation {
    /// The inward and outward legs meet at the slit. Reversing the order on
    /// dismissal keeps the card's frozen artwork out of the returning wings.
    static func handoff(to destination: NotchHandoff, onCard: Bool, reduceMotion: Bool) -> Animation? {
        guard destination != .inactive, !reduceMotion else { return nil }
        let inward = 0.13
        let outward = 0.22
        let arriving = (destination == .card) == onCard
        return arriving ? .easeOut(duration: outward).delay(inward) : .easeIn(duration: inward)
    }
}
