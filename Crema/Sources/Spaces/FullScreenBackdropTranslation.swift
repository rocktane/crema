import CoreGraphics
import Foundation

/// Pure reading of the window list into the displays showing a full-screen
/// space. Above the border so a test can pin which keys and values decide it;
/// `CGWindowListCopyWindowInfo` itself is the one call no unit test makes.
///
/// The marker: on a full-screen space macOS puts an on-screen window owned by
/// `WindowManager`, one level above the desktop window, covering the display's
/// exact bounds ("Fullscreen Backdrop"); a desktop space has none. No API names
/// it, so the reading is measured, not documented: 2026-12-16, macOS 27.3
/// (26C62), MacBook Pro 18,3, one display, with scripts/probes/fullscreen-backdrop.swift.
/// The backdrop was already in the list when `activeSpaceDidChangeNotification`
/// arrived, entering and leaving, and gone the same way. Invalidated by a
/// full-screen space for which the probe prints no backdrop, or a desktop one
/// for which it prints one. Unmeasured: several displays, and "Displays have
/// separate Spaces" turned off.
///
/// Read by level, owner and bounds, never by the window's name: a name of
/// another process's window may be withheld without Screen Recording access,
/// while owner, layer and bounds are not. An unreadable list is no full-screen
/// display: wrongly hiding now playing on a desktop costs more than showing it
/// over a full-screen app, which is how Crema behaved before this reading.
enum FullScreenBackdropTranslation {
    /// A display the reading can match: its UUID and its bounds in CoreGraphics'
    /// global space (`CGDisplayBounds`), the space `kCGWindowBounds` is in too
    /// (origin at the main display's upper-left), so no flip sits between them.
    struct Display: Equatable, Sendable {
        var id: DisplayUUID
        var bounds: CGRect
    }

    static let backdropOwner = "WindowManager"

    /// One above `kCGDesktopWindowLevel`, where the probe found the backdrop; the
    /// wallpaper sits one below it, owned by the same process.
    static var backdropLayer: Int {
        Int(CGWindowLevelForKey(.desktopWindow)) + 1
    }

    static func displays(in windowList: [[String: Any]]?, among displays: [Display]) -> Set<DisplayUUID> {
        guard let windowList else { return [] }
        let backdrops = windowList.compactMap(backdropBounds)
        return Set(displays.filter { display in backdrops.contains(display.bounds) }.map(\.id))
    }

    private static func backdropBounds(_ window: [String: Any]) -> CGRect? {
        guard (window[kCGWindowLayer as String] as? NSNumber)?.intValue == backdropLayer,
              window[kCGWindowOwnerName as String] as? String == backdropOwner,
              let bounds = window[kCGWindowBounds as String] as? NSDictionary
        else { return nil }
        return CGRect(dictionaryRepresentation: bounds as CFDictionary)
    }
}
