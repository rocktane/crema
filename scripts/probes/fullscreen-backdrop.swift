// Which on-screen window says a display is showing a full-screen space, and is it
// already there when the Spaces change is posted?
//
// Crema keeps now playing off a display while an app fills it in full screen
// (Crema/Sources/Spaces/FullScreenBackdropTranslation.swift). No API names a
// full-screen space; the reading keys on a window macOS puts there: owned by
// WindowManager, one level above the desktop window, as large as the display.
//
// Run it, then within 30 s put an app in full screen (the green button) and take
// it out again. It prints every window at the backdrop level, with the
// display bounds for comparison, at start and at each Spaces change, then again
// 0.3 s later to catch a list that settles late.
//
// Measured with this probe 2026-12-16, macOS 27.3 (26C62), MacBook Pro 18,3,
// one display (1800×1169 pt). Desktop: no window at the level. Full screen:
// "WindowManager (0, 0, 1800, 1169)" on the Spaces change itself, entering, and
// gone on the change itself, leaving; the 0.3 s re-read agreed both times.
// Unmeasured: several displays, and "Displays have separate Spaces" off.
// Invalidated by a full-screen space that prints no WindowManager line, a desktop
// that prints one, or a Spaces change whose first line disagrees with its re-read.
//
// Read-only.
//
// Run: swift scripts/probes/fullscreen-backdrop.swift
import AppKit

let level = Int(CGWindowLevelForKey(.desktopWindow)) + 1

func show(_ tag: String) {
    var count: UInt32 = 0
    CGGetActiveDisplayList(0, nil, &count)
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    CGGetActiveDisplayList(count, &ids, &count)
    print(tag, "displays", ids.map { CGDisplayBounds($0) })
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    for window in list where (window[kCGWindowLayer as String] as? Int) == level {
        let owner = window[kCGWindowOwnerName as String] as? String ?? "?"
        let bounds = (window[kCGWindowBounds as String] as? NSDictionary)
            .flatMap { CGRect(dictionaryRepresentation: $0 as CFDictionary) }
        print("  ", owner, bounds.map { "\($0)" } ?? "?")
    }
    fflush(stdout)
}

show("start")
NSWorkspace.shared.notificationCenter.addObserver(
    forName: NSWorkspace.activeSpaceDidChangeNotification,
    object: nil,
    queue: .main
) { _ in
    show("SPACES CHANGE")
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { show("  +0.3 s") }
}

DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
    show("end")
    exit(0)
}

NSApplication.shared.run()
