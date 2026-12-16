/// Capability: which displays are showing a full-screen space right now.
///
/// The one consumer is the frame pass, which keeps the now-playing appearance off
/// a display while an app fills it in full screen; the HUDs stay, because with
/// native suppression on they are the only feedback a key gets
/// (docs/DECISIONS.md: full-screen-hides-now-playing). Only display UUIDs cross
/// this line: the window list and its dictionaries stay at the border.
@MainActor
protocol FullScreenSpaceSource: AnyObject {
    /// The authoritative current set, readable synchronously so the first frame
    /// pass is already right: Crema launched while a full-screen space is up hears
    /// no Spaces change, and a consumer following only `updates` would draw now
    /// playing over it until the user switched spaces.
    var fullScreenDisplays: Set<DisplayUUID> { get }

    /// Each value is what an authoritative re-read returned, not a transition: a
    /// Spaces change is posted for any space switch on any display, so repeats are
    /// ordinary and the consumer's guarded write absorbs them.
    var updates: AsyncStream<Set<DisplayUUID>> { get }
}
