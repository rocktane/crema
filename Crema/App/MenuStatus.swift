/// What the menu bar has to say right now, split into the blocks it says it in:
/// the warnings that need the user, and the media the app is watching.
///
/// The hierarchy is the decision — what needs attention first, the transport
/// last — and it lives here rather than in the menu's ViewBuilder so the order
/// and the gating are pinned by tests instead of resting on the shape of a view
/// body (docs/DECISIONS.md: menu-status-before-warnings).
/// Nothing here knows a string: the view maps each case to its localized sentence
/// and, where there is one, to its repair.
struct MenuStatus {
    /// The blocks the menu is built from, in the order they appear, each one a
    /// menu section. A block with nothing to say is ABSENT rather than empty — an
    /// empty section would still draw the separator that opens it, over nothing.
    ///
    /// What is deliberately not a block: the app's own actions (Settings, updates,
    /// quit). They are unconditional, so there is no gating to pin, and the update
    /// item exists only in Release — a case for it here would be one the
    /// Debug-hosted suite can never reach, which is exactly the reason that item
    /// stays in the scene body. Nor are the replacement switch and the Style
    /// submenu: Settings carries both, and the menu stays short.
    enum Block: Hashable {
        case warnings
        case media
    }

    /// The one-click repair a warning offers, when there is one to offer.
    enum Action: Equatable {
        case grantAccessibility
        case retrySuppression
        /// Not a repair but the walk to one: nothing in this app revives a dead
        /// media source, and the Permissions tab is where the backup reader's
        /// Automation requirement is stated and granted. It exists so the line under
        /// it can state the requirement instead of spelling out a route.
        case openPermissionsTab
        case reactivateLoginItem
        case openLoginItemsSettings
    }

    /// A warning that offers no repair, so the fact itself is its item.
    enum Fact: Equatable {
        case betterDisplayAheadAndSilent
        case anotherAppAhead(String)
        case mediaControlsBlocked
    }

    /// What a warning's item IS: the repair it offers or, with none, the fact.
    /// Exhaustive on both sides, so a warning cannot be added without choosing one,
    /// and a fact cannot be added without its words — `CremaMenu` maps `Fact`
    /// exhaustively, where an optional lookup would let a warning draw nothing.
    enum Item: Equatable {
        case repair(Action)
        case fact(Fact)
    }

    /// Something the user can act on, or at least needs to know. Ordered by
    /// urgency; see `init`.
    enum Warning: Equatable {
        case accessibilityMissing
        /// The domains whose native indicator is back after a failed apply, in the
        /// enum's declared order so the same set never reads two different ways.
        case suppressionSuspended([OSDSuppressionDomain])
        case betterDisplayAheadAndSilent
        case anotherAppAhead(String)
        case nowPlayingUnavailable
        case mediaControlsBlocked
        case loginItemRevoked
        case loginItemNeedsApproval

        /// Exhaustive on purpose: a warning added without deciding whether it is a
        /// repair or a fact does not compile.
        var item: Item {
            switch self {
            case .accessibilityMissing: .repair(.grantAccessibility)
            case .suppressionSuspended: .repair(.retrySuppression)
            case .nowPlayingUnavailable: .repair(.openPermissionsTab)
            case .loginItemRevoked: .repair(.reactivateLoginItem)
            case .loginItemNeedsApproval: .repair(.openLoginItemsSettings)
            case .betterDisplayAheadAndSilent: .fact(.betterDisplayAheadAndSilent)
            case .anotherAppAhead(let app): .fact(.anotherAppAhead(app))
            case .mediaControlsBlocked: .fact(.mediaControlsBlocked)
            }
        }

        /// The repair this warning offers, read off `item`.
        var action: Action? {
            guard case .repair(let action) = item else { return nil }
            return action
        }
    }

    let blocks: [Block]
    let warnings: [Warning]

    /// Derives both lists from one reading of the app's state. An initializer
    /// rather than a factory because the type IS that derivation — there is no
    /// MenuStatus that was not read off the running app.
    init(
        accessibilityGranted: Bool,
        suspendedDomains: Set<OSDSuppressionDomain>,
        chainNotice: MediaKeyChainNotice,
        nowPlayingActive: Bool,
        mediaCommandsAvailable: Bool,
        loginOutcome: LoginItemReconciler.Outcome
    ) {
        let suspended = OSDSuppressionDomain.allCases.filter(suspendedDomains.contains)

        var warnings: [Warning] = []
        // Urgency order, and the order is the contract: Accessibility first,
        // because without it no media key arrives at all and the chain reading
        // below cannot even see us; launch-at-login last, because it is about the
        // next launch rather than this session.
        if !accessibilityGranted { warnings.append(.accessibilityMissing) }
        if !suspended.isEmpty { warnings.append(.suppressionSuspended(suspended)) }
        if let warning = Self.chainWarning(for: chainNotice) { warnings.append(warning) }
        if !nowPlayingActive { warnings.append(.nowPlayingUnavailable) }
        if !mediaCommandsAvailable { warnings.append(.mediaControlsBlocked) }
        if let warning = Self.loginWarning(for: loginOutcome) { warnings.append(warning) }
        self.warnings = warnings

        var blocks: [Block] = []
        if !warnings.isEmpty { blocks.append(.warnings) }
        // The media block is gated on the chain being alive, and on the SAME value
        // the warning above it comes from: with no source reporting, a media section
        // would state as news what the warning right above just said. Alive with
        // nothing playing, the section draws nothing (NowPlayingMenuSection).
        if nowPlayingActive { blocks.append(.media) }
        self.blocks = blocks
    }

    // The switches live out here rather than inline: inline, together they carry
    // enough branches to put the derivation past the cyclomatic ceiling the CI
    // enforces.

    private static func chainWarning(for notice: MediaKeyChainNotice) -> Warning? {
        switch notice {
        case .betterDisplayAheadAndSilent: .betterDisplayAheadAndSilent
        case .anotherAppAhead(let app): .anotherAppAhead(app)
        case .drawingFromBetterDisplay, .quiet: nil
        }
    }

    private static func loginWarning(for outcome: LoginItemReconciler.Outcome) -> Warning? {
        switch outcome {
        case .revokedByUpdate: .loginItemRevoked
        case .needsApproval: .loginItemNeedsApproval
        case .quiet, .userRemoved: nil
        }
    }
}
