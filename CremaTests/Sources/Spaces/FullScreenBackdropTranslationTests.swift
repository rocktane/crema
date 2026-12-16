import CoreGraphics
import Foundation
import Testing
@testable import Crema

/// The window list read into full-screen displays. Fixtures carry the keys and
/// value types `CGWindowListCopyWindowInfo` returned on the probe
/// (scripts/probes/fullscreen-backdrop.swift): layer and bounds as numbers, the
/// bounds as the dictionary `CGRect(dictionaryRepresentation:)` decodes.
struct FullScreenBackdropTranslationTests {
    private static let builtIn = FullScreenBackdropTranslation.Display(
        id: DisplayUUID(rawValue: "BUILT-IN"),
        bounds: CGRect(x: 0, y: 0, width: 1800, height: 1169)
    )
    private static let external = FullScreenBackdropTranslation.Display(
        id: DisplayUUID(rawValue: "EXTERNAL"),
        bounds: CGRect(x: 1800, y: -200, width: 2560, height: 1440)
    )

    private static func window(
        owner: String = FullScreenBackdropTranslation.backdropOwner,
        layer: Int = FullScreenBackdropTranslation.backdropLayer,
        bounds: CGRect
    ) -> [String: Any] {
        [
            kCGWindowOwnerName as String: owner,
            kCGWindowLayer as String: NSNumber(value: layer),
            kCGWindowBounds as String: bounds.dictionaryRepresentation as NSDictionary,
        ]
    }

    private static func read(_ list: [[String: Any]]?) -> Set<DisplayUUID> {
        FullScreenBackdropTranslation.displays(in: list, among: [builtIn, external])
    }

    @Test func aBackdropNamesTheDisplayItCovers() {
        #expect(Self.read([Self.window(bounds: Self.external.bounds)]) == [Self.external.id])
    }

    @Test func aDesktopSpaceHasNoBackdrop() {
        // What the probe listed on the desktop, one level down and one up: the
        // wallpaper, owned by the same process, and an ordinary app window as
        // large as the display.
        let desktop = [
            Self.window(layer: FullScreenBackdropTranslation.backdropLayer - 2, bounds: Self.builtIn.bounds),
            Self.window(owner: "Safari", layer: 0, bounds: Self.builtIn.bounds),
        ]
        #expect(Self.read(desktop).isEmpty)
    }

    @Test func anotherOwnerAtTheBackdropLevelIsNotABackdrop() {
        // A wallpaper app may draw at a desktop level: hiding now playing there
        // would take it away from a desktop.
        #expect(Self.read([Self.window(owner: "Plash", bounds: Self.builtIn.bounds)]).isEmpty)
    }

    @Test func aBackdropMustCoverTheWholeDisplay() {
        let partial = CGRect(x: 0, y: 39, width: 1800, height: 1130)
        #expect(Self.read([Self.window(bounds: partial)]).isEmpty)
    }

    @Test func eachDisplayAnswersForItself() {
        let both = [Self.window(bounds: Self.builtIn.bounds), Self.window(bounds: Self.external.bounds)]
        #expect(Self.read(both) == [Self.builtIn.id, Self.external.id])
    }

    @Test func anUnreadableListIsNoFullScreenDisplay() {
        // Fails toward showing now playing: the behaviour before this reading.
        #expect(Self.read(nil).isEmpty)
        #expect(Self.read([[kCGWindowLayer as String: "not a number"]]).isEmpty)
    }
}
