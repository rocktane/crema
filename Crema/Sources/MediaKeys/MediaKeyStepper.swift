/// Pure step arithmetic for native-OSD suppression: once the tap consumes a
/// key, the system no longer applies the change — the app becomes the only
/// applier and owes the user the native feel. Native scale: 16 steps across
/// the 0...1 range; holding Option+Shift switches to quarter-steps (64). A
/// caller may ask for more coarse steps (the screen brightness setting); the
/// fine step never gets coarser than the coarse one.
enum MediaKeyStepper {
    /// The native count of coarse steps across the range.
    static let nativeSteps = 16
    /// Internal: OSDApplyVerification reads it to size the verify tolerance
    /// under a fine step.
    static let fineStep: Double = 1.0 / 64.0

    /// The next value for a step key from the current normalized value,
    /// clamped to 0...1. Nil for keys that are not steps (mute is a toggle,
    /// not arithmetic). `steps` is how many coarse steps span the range.
    static func next(from current: Double, key: MediaKey, fine: Bool, steps: Int = nativeSteps) -> Double? {
        guard let delta = delta(for: key, fine: fine, steps: steps) else { return nil }
        return min(1, max(0, current + delta))
    }

    private static func delta(for key: MediaKey, fine: Bool, steps: Int) -> Double? {
        let coarse = 1.0 / Double(max(steps, 1))
        let step = fine ? min(fineStep, coarse) : coarse
        switch key {
        case .volumeUp, .screenBrightnessUp, .keyboardBrightnessUp:
            return step
        case .volumeDown, .screenBrightnessDown, .keyboardBrightnessDown:
            return -step
        case .mute:
            return nil
        }
    }
}
