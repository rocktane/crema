import Testing
@testable import Crema

/// What the menu says, in which block, and in what order. The blocks ARE the
/// hierarchy — what needs the user, then the media — and the gating is where it
/// rots in silence: a media section under the line saying nothing is reporting
/// contradicts it. All of it lives in MenuStatus and is pinned here, not in a view
/// body no test can reach (docs/DECISIONS.md: menu-status-before-warnings).
struct MenuStatusTests {

    /// A healthy app on hardware that honours the declaration, with every fact
    /// overridable one at a time.
    private func status(
        accessibilityGranted: Bool = true,
        suspendedDomains: Set<OSDSuppressionDomain> = [],
        chainNotice: MediaKeyChainNotice = .quiet,
        nowPlayingActive: Bool = true,
        mediaCommandsAvailable: Bool = true,
        loginOutcome: LoginItemReconciler.Outcome = .quiet
    ) -> MenuStatus {
        MenuStatus(
            accessibilityGranted: accessibilityGranted,
            suspendedDomains: suspendedDomains,
            chainNotice: chainNotice,
            nowPlayingActive: nowPlayingActive,
            mediaCommandsAvailable: mediaCommandsAvailable,
            loginOutcome: loginOutcome
        )
    }

    @Test func theMenuIsTwoBlocksAndTheOrderIsTheContract() {
        // A healthy Mac says nothing but the media; the switch and the Style
        // submenu live in Settings alone, so the menu stays short.
        #expect(status().blocks == [.media])
        // A warning comes before the media: what needs the user above, the
        // transport it does not govern below.
        #expect(status(mediaCommandsAvailable: false).blocks == [.warnings, .media])
    }

    @Test func theNeighboursReportIsNotAWarning() {
        #expect(status(chainNotice: .drawingFromBetterDisplay).warnings.isEmpty)
    }

    @Test func aDeadChainNeverPutsATransportUnderTheLineThatSaysItIsDead() {
        // With no media source reporting, a media section states as news what the
        // warning right above it already said, and holds nothing a user can act on.
        // The gate lives here, tied to the warning it belongs to, rather than in a
        // view body no test can reach.
        let dead = status(nowPlayingActive: false)
        #expect(!dead.blocks.contains(.media))
        #expect(dead.warnings.contains(.nowPlayingUnavailable))
        #expect(status().blocks.contains(.media))
    }

    @Test func aHealthyAppWarnsAboutNothing() {
        #expect(status().warnings.isEmpty)
    }

    @Test func withEverythingBrokenNoEmptyBlockIsBuilt() {
        // Everything off or broken: the arrangement where every gate fires at once.
        // What it pins is absence — no media block whose empty section would still
        // draw the separator that opens it, over nothing.
        let broken = status(
            accessibilityGranted: false,
            nowPlayingActive: false,
            mediaCommandsAvailable: false
        )
        #expect(broken.blocks == [.warnings])
    }

    @Test func aSuspendedDomainIsNews() {
        // Suppression is engaged and one channel's native indicator is back: the
        // warning is what the user needs. Domains in declared order, so the same set never reads two ways.
        let suspended = status(suspendedDomains: [.keyboardBrightness, .volume])
        #expect(suspended.warnings == [.suppressionSuspended([.volume, .keyboardBrightness])])
    }

    @Test func approvalPendingIsAWarningOfItsOwn() {
        // A non-throwing register() can park for approval: nothing opens at login
        // yet. A registration waiting on the user is a warning, with the walk to
        // Login Items under it, never a status row.
        let pending = status(loginOutcome: .needsApproval)
        #expect(pending.warnings == [.loginItemNeedsApproval])
    }

    @Test func warningsComeInAFixedOrderMostUrgentFirst() {
        // Everything wrong at once — the shape a fresh, broken install really takes.
        // Accessibility leads because without it no media key arrives at all;
        // launch-at-login trails because it is about the next launch.
        let bad = status(
            accessibilityGranted: false,
            suspendedDomains: [.volume],
            chainNotice: .anotherAppAhead("Some Other App"),
            nowPlayingActive: false,
            mediaCommandsAvailable: false,
            loginOutcome: .revokedByUpdate
        )
        #expect(bad.warnings == [
            .accessibilityMissing,
            .suppressionSuspended([.volume]),
            .anotherAppAhead("Some Other App"),
            .nowPlayingUnavailable,
            .mediaControlsBlocked,
            .loginItemRevoked,
        ])
    }

    @Test func onlyAWarningWithARepairOffersOne() {
        // The PAIRING itself: a retry button under the login warning would ship
        // green otherwise, since the menu's switch is compile-checked for
        // exhaustiveness and not for correctness.
        #expect(MenuStatus.Warning.accessibilityMissing.action == .grantAccessibility)
        #expect(MenuStatus.Warning.suppressionSuspended([.volume]).action == .retrySuppression)
        #expect(MenuStatus.Warning.loginItemRevoked.action == .reactivateLoginItem)
        #expect(MenuStatus.Warning.loginItemNeedsApproval.action == .openLoginItemsSettings)
        // No button revives a dead media source, but the trail out of it is a place
        // in this app — the tab where the backup reader's requirement is granted —
        // so the sentence above it stops naming the tab and this walks there.
        #expect(MenuStatus.Warning.nowPlayingUnavailable.action == .openPermissionsTab)
        // Naming who is ahead in the tap chain is all the app can honestly do, and
        // a command the player refused has no repair on this side.
        #expect(MenuStatus.Warning.anotherAppAhead("Some Other App").action == nil)
        #expect(MenuStatus.Warning.betterDisplayAheadAndSilent.action == nil)
        #expect(MenuStatus.Warning.mediaControlsBlocked.action == nil)
    }

    @Test func aWarningWithoutARepairIsItsOwnFact() {
        // The item a warning draws is chosen here, exhaustively: a repair becomes the
        // button, and a warning with none is drawn as its fact. Kills a fact mapped to
        // the wrong one — or losing the neighbour's name on the way.
        #expect(MenuStatus.Warning.betterDisplayAheadAndSilent.item == .fact(.betterDisplayAheadAndSilent))
        #expect(MenuStatus.Warning.anotherAppAhead("Some Other App").item == .fact(.anotherAppAhead("Some Other App")))
        #expect(MenuStatus.Warning.mediaControlsBlocked.item == .fact(.mediaControlsBlocked))
        #expect(MenuStatus.Warning.accessibilityMissing.item == .repair(.grantAccessibility))
    }
}
