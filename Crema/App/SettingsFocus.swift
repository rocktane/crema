import AppKit
import Carbon.HIToolbox
import SwiftUI

extension EnvironmentValues {
    @Entry var showsTileFocus = true
}

/// AppKit can assign initial focus before the user interacts with Settings.
/// Observe the input method without consuming Tab or changing the responder.
struct SettingsFocus: NSViewRepresentable {
    @Binding var keyboard: Bool

    func makeNSView(context: Context) -> Observer {
        let view = Observer()
        view.changed = { keyboard = $0 }
        return view
    }

    func updateNSView(_ nsView: Observer, context: Context) {}

    static func dismantleNSView(_ nsView: Observer, coordinator: ()) {
        nsView.stop()
    }

    final class Observer: NSView {
        var changed: ((Bool) -> Void)?
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            stop()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown]) { [weak self] event in
                guard let self, let window, event.window === window else { return event }
                if event.type != .keyDown {
                    changed?(false)
                } else if event.keyCode == kVK_Tab {
                    changed?(true)
                }
                return event
            }
        }

        func stop() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }
    }
}
