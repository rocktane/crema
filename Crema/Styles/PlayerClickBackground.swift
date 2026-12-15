import SwiftUI

/// A sibling behind the content lets the scrubber and transport own their
/// gestures, including a drag that ends outside the scrubber.
struct PlayerClickBackground: View {
    let coordinator: Coordinator
    @AppStorage(Preferences.playerClickKey) private var action: PlayerClickAction = .doNothing

    var body: some View {
        if action != .doNothing {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { coordinator.playerClicked(action) }
        }
    }
}
