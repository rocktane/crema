import AppKit

/// The Settings window as AppKit sees it: opened from outside any SwiftUI view,
/// and the Dock tile that stands for it while it is open.
///
/// Opening goes through the app menu's own Settings item: `openSettings` is a
/// no-op outside a scene, and SwiftUI answers a bare `showSettingsWindow:` sent
/// from elsewhere with a log line asking for `SettingsLink` instead. The item is
/// the one the Settings scene puts in the app menu with ⌘,, which an accessory
/// app still has even though it never shows it; the bare action stays as the
/// fallback should that menu ever lose it.
///
/// The Dock tile: an accessory app has none, and a window with no tile and no
/// app menu disappears behind the next app the user switches to. So the app is
/// a regular one exactly while Settings is on screen, and an accessory again
/// once it closes.
@MainActor
enum SettingsWindowAccess {
    static func open() {
        NSApp.activate()
        if let appMenu = NSApp.mainMenu?.items.first?.submenu,
           let index = appMenu.items.firstIndex(where: { $0.keyEquivalent == "," && $0.keyEquivalentModifierMask == .command }) {
            appMenu.performActionForItem(at: index)
        } else {
            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        }
    }

    static func didAppear() {
        guard NSApp.activationPolicy() != .regular else { return }
        NSApp.setActivationPolicy(.regular)
        // Becoming regular does not bring the app forward on its own, and the
        // window that caused it is the one the user is reaching for.
        NSApp.activate()
    }

    static func didDisappear() {
        guard NSApp.activationPolicy() != .accessory else { return }
        NSApp.setActivationPolicy(.accessory)
    }
}
