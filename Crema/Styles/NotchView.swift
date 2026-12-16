import SwiftUI

/// Notch skin. Same discipline as CardView: shape/content derive from the
/// Coordinator's layers (through the display policy, which names the ones this
/// panel draws: `presentedState`), the live scrubber position is read by the
/// row's own view (`LiveScrubberRow`), intents go
/// back as Coordinator method calls, no domain copies in @State. Hover detection
/// is not here: the panel's SurfaceHoverMonitor drives it against stable
/// regions, so the view never reacts to the animating frame.
///
/// At rest the opaque outline retracts completely behind the camera. Every
/// appearance grows OUT of the hardware and every disappearance shrinks back
/// INTO it, under one animation (`motion`). The content is laid out at the size of
/// the layout it belongs to and the morphing outline reveals or hides it, so
/// nothing reflows while the surface travels; it only crossfades. Closed, the
/// surface may show the live activity beside the slit, and it leans toward a
/// pointer resting on it (`displayPolicy.peeking`) before that pointer opens it.
@MainActor
struct NotchView: View, SurfaceStyleBody {
    /// The shared surface vocabulary (SurfaceStyleCore); aliased so call sites
    /// and tests keep the per-skin spelling.
    typealias LayoutKind = SurfaceLayoutKind

    @AppStorage(Preferences.notchArtworkSizeKey) private var artworkSize: ArtworkSize = .medium
    let coordinator: Coordinator
    var displayPolicy = SurfaceDisplayPolicy()

    /// Slit height for this display (injected by the panel). Content insets below
    /// it so nothing renders on the camera's dead-zone pixels.
    @Environment(\.notchSlitInset) private var slitInset
    @Environment(\.surfaceStateSizes) private var stateSizes
    @Environment(\.surfaceSizeReporter) private var reportSurfaceSize
    @AppStorage(Preferences.showsLiveActivityKey) private var liveActivityEnabled = Preferences.defaultShowsLiveActivity

    /// Not private: SurfaceStyleBody's motion gates read it.
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    /// Storage only; the rule lives in `SurfaceProvenance`.
    @State var provenance = SurfaceProvenance()

    var body: some View {
        surface
            // The rendered size is the click-interactive truth: view-only shortens
            // the surface, so the panel must follow what is actually drawn.
                .onGeometryChange(for: CGSize.self, of: { $0.size }, action: { size in
                    reportSurfaceSize?(size)
                })
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .onChange(of: contentKind) { _, newValue in
                    provenance.advance(to: newValue)
                }
    }

    /// What the outline is doing, as one value: the motion spring keys on it, so
    /// the HUD's level and the scrubber's ticks never animate the surface.
    private struct MotionKey: Equatable {
        var layout: LayoutKind
        var liveActivity: Bool
        var peeking: Bool
        var showsControls: Bool
    }

    private var motionKey: MotionKey {
        MotionKey(layout: layoutKind, liveActivity: showsLiveActivity, peeking: peeking, showsControls: showsControls)
    }

    /// One animation for the whole outline, chosen by where it is going: the lively
    /// open out of the slit, the continuous close back into it, the short
    /// lean toward a resting pointer. Dry under Reduce Motion, where only the
    /// content's fade survives.
    private var motion: Animation? {
        guard !reduceMotion else { return nil }
        if layoutKind == .empty {
            return peeking ? SurfaceAnimation.notchPeek : SurfaceAnimation.notchClose
        }
        return isExpanded || provenance.previous == .empty ? SurfaceAnimation.notchOpen : SurfaceAnimation.close
    }

    private var handoffMotion: Animation? {
        guard layoutKind == .empty, provenance.previous == .empty,
              displayPolicy.notchHandoff != .inactive else { return motion }
        return SurfaceAnimation.handoff(to: displayPolicy.notchHandoff, onCard: false, reduceMotion: reduceMotion)
    }

    @ViewBuilder private var surface: some View {
        let outline = Self.shape(for: layoutKind)
        Group {
            if let size = surfaceSize {
                content.frame(width: size.width, height: size.height, alignment: .top)
            } else {
                content
            }
        }
        // Uniform opaque black, no material and no stroke: the notch style
        // camouflages with the physical cutout (Dynamic Island), so any gray or
        // highlight would read as a seam against the hardware. The clip bounds
        // the content, laid out at its own layout's size, to the outline as it
        // travels.
        .background {
            if layoutKind == .compact || layoutKind == .expanded {
                PlayerClickBackground(coordinator: coordinator)
            }
        }
        .background(Color.black)
        .clipShape(outline)
        // Only a transfer between closed panels changes the timing. Pointer
        // movements still use the peek spring while the wings are visible.
        .animation(handoffMotion, value: displayPolicy.notchHandoff)
        .animation(motion, value: motionKey)
        // Fixed black background ⇒ fixed dark palette, regardless of the
        // system appearance.
        .environment(\.colorScheme, .dark)
        // Closed, the surface still draws what it showed last, faded out: out
        // of reach of VoiceOver, and its loops stopped.
        .accessibilityHidden(layoutKind == .empty && !showsLiveActivity)
    }

    /// The inner content at its own layout's size, crossfading between layouts
    /// while the outline morphs around it, with the live activity over it while
    /// the notch is closed. The decoded cover and the accent ride above the
    /// branches so their state survives every branch swap.
    @ViewBuilder private var content: some View {
        ZStack(alignment: .top) {
            stateContent
                .frame(width: contentSize?.width, height: contentSize?.height, alignment: .top)
                .opacity(layoutKind == .empty ? 0 : 1)
                .environment(\.surfaceIsShown, layoutKind != .empty)
            if showsLiveActivity, let live = stateSizes?.liveActivity {
                NotchLiveActivity(
                    coordinator: coordinator,
                    size: live,
                    slitWidth: stateSizes?.rest?.width ?? 0
                )
                .transition(liveTransition)
            }
        }
    }

    private var liveTransition: AnyTransition {
        guard displayPolicy.notchHandoff != .inactive, !reduceMotion else { return .opacity }
        let slit = stateSizes?.rest?.width ?? 0
        let width = stateSizes?.liveActivity?.width ?? 0
        guard width > 0 else { return .opacity }
        return .scale(scale: slit / width, anchor: .center).combined(with: .opacity)
    }

    @ViewBuilder private var stateContent: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: slitInset)
            ZStack {
                switch drawnContent {
                case .empty:
                    Color.clear
                case .nowPlayingCompact(let track):
                    compactContent(track).allowsHitTesting(false).transition(Self.contentTransition)
                case .nowPlayingExpanded(let track):
                    expandedContent(track).transition(Self.contentTransition)
                case .hud(let hud):
                    hudContent(hud).transition(Self.contentTransition)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Clear of the outline's flared top corners, which pull the body in
            // by their radius on each side.
            .padding(.horizontal, Self.shape(for: effectiveLayoutKind).topRadius)
        }
        .artworkImage(from: coverArtwork)
        .artworkAccent(from: coverArtwork)
    }

    /// Content arriving or leaving drifts from the top, where the surface grows
    /// from, and comes into focus as it settles.
    private static let contentTransition = AnyTransition.modifier(
        active: NotchContentArrival(progress: 0),
        identity: NotchContentArrival(progress: 1)
    )

    /// The outline: bottom corners flare more than the top, and the radii open
    /// up when expanded. Closed, it takes the compact radii at the slit's size.
    nonisolated static func shape(for kind: LayoutKind) -> NotchShape {
        switch kind {
        case .expanded:
            NotchShape(topRadius: NotchMetrics.expandedTopRadius, bottomRadius: NotchMetrics.expandedBottomRadius)
        default:
            NotchShape(topRadius: NotchMetrics.compactTopRadius, bottomRadius: NotchMetrics.compactBottomRadius)
        }
    }

    /// Whether the closed notch shows the live activity right now: the setting,
    /// music actually playing, and this panel showing now playing at all.
    private var showsLiveActivity: Bool {
        liveActivityEnabled
            && displayPolicy.notchHandoff != .card
            && layoutKind == .empty
            && coordinator.mediaActive
            && displayPolicy.showsNowPlaying
            && displayPolicy.surface.drawsNowPlaying
            && stateSizes?.liveActivity != nil
    }

    private var peeking: Bool {
        layoutKind == .empty && displayPolicy.peeking
    }

    /// The outline's size: the layout's own while open, the slit (or the live
    /// activity) while closed, a little more under a resting pointer.
    private var surfaceSize: CGSize? {
        guard let stateSizes else { return nil }
        return Self.outlineSize(
            for: layoutKind,
            in: artworkSize.fitting(stateSizes, standard: NotchMetrics.expandedArtworkSide),
            showsControls: showsControls,
            liveActivity: showsLiveActivity,
            peeking: peeking
        )
    }

    /// The size the content is laid out at: the layout it shows, or while closed
    /// the one it showed last (`effectiveLayoutKind`), so the clip shrinking over
    /// it never squeezes it.
    private var contentSize: CGSize? {
        guard let stateSizes else { return nil }
        let fitted = artworkSize.fitting(stateSizes, standard: NotchMetrics.expandedArtworkSide)
        return Self.surfaceSize(for: effectiveLayoutKind, in: fitted, showsControls: showsControls)
    }

    nonisolated static func outlineSize(
        for kind: LayoutKind,
        in stateSizes: SurfaceStateSizes,
        showsControls: Bool,
        liveActivity: Bool,
        peeking: Bool
    ) -> CGSize {
        guard kind == .empty, let rest = stateSizes.rest else {
            return surfaceSize(for: kind, in: stateSizes, showsControls: showsControls)
        }
        // A separate opacity animation would leave a translucent silhouette
        // over the menu bar while the outline is still moving.
        if !liveActivity, !peeking { return CGSize(width: rest.width, height: 0) }
        var size = liveActivity ? (stateSizes.liveActivity ?? rest) : rest
        if peeking {
            size.width += 2 * NotchMetrics.peekGrowth
            size.height += NotchMetrics.peekDrop
        }
        return size
    }

    // One-line delegates into SurfaceLayout (the shared implementation): the
    // per-skin fact is only which Metrics feeds controlsSectionHeight, and the
    // per-view spelling is what SurfaceEmptyGeometryTests pins.
    nonisolated static func surfaceSize(
        for kind: LayoutKind,
        in stateSizes: SurfaceStateSizes,
        showsControls: Bool
    ) -> CGSize {
        SurfaceLayout.surfaceSize(
            for: kind, in: stateSizes, showsControls: showsControls,
            controlsSectionHeight: NotchMetrics.controlsSectionHeight
        )
    }

    nonisolated static func effectiveLayoutKind(layout: LayoutKind, lastVisible: LayoutKind) -> LayoutKind {
        SurfaceLayout.effectiveLayoutKind(layout: layout, lastVisible: lastVisible)
    }

    /// Binds the shared freeze rule to this view's provenance @State — here it
    /// freezes the content's layout while the outline closes over it (see
    /// SurfaceLayout.effectiveLayoutKind for the contract).
    private var effectiveLayoutKind: LayoutKind {
        Self.effectiveLayoutKind(layout: layoutKind, lastVisible: provenance.lastVisible)
    }

    // MARK: - Rendering

    private func compactContent(_ track: NowPlaying) -> some View {
        let side = artworkSize.side(standard: NotchMetrics.compactArtworkSide)
        return HStack(spacing: NotchMetrics.compactGap) {
            ArtworkView(side: side, cornerRadius: NotchMetrics.compactArtworkRadius(side: side))
            // The family's type ramp, single line — the narrow band carries
            // no artist. It also takes the flexible role, pinning the waveform
            // to the trailing edge: a Spacer would do the same and charge for
            // it, because each of its neighbours pays the HStack's own spacing —
            // the gap beside it lands doubled (8 becomes 16), 8 pt of title
            // spent on air on the narrowest surface in the app. Same rule the
            // card's rows follow.
            TrackTextStack(title: track.title, artist: nil)
                .frame(maxWidth: .infinity, alignment: .leading)
            WaveformGlyph(animating: track.isPlaying)
        }
        .padding(.horizontal, NotchMetrics.contentPaddingHorizontal)
    }

    /// The reference layout on the narrow band: artwork + stacked text up top,
    /// thin scrubber, transport block at the base — the slit width has no room
    /// for a side-by-side control row. Fixed section heights sum to the
    /// derived expanded drop, so no dead space can pool between rows.
    private func expandedContent(_ track: NowPlaying) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: NotchMetrics.expandedGap) {
                ArtworkView(
                    side: artworkSize.expandedSide(standard: NotchMetrics.expandedArtworkSide),
                    cornerRadius: NotchMetrics.expandedArtworkRadius
                )
                // Flexible role on the text again, never a trailing Spacer: the
                // Spacer is a subview like any other, so the row pays its gap to
                // reach it — 8 pt of title column for nothing (see compactContent).
                TrackTextStack(title: track.title, artist: track.artist, scrolls: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .allowsHitTesting(false)
            .padding(.horizontal, NotchMetrics.expandedPaddingHorizontal)
            .frame(height: artworkSize.headerHeight(standard: NotchMetrics.expandedArtworkSide))
            scrubber
                .padding(.horizontal, NotchMetrics.scrubberPaddingHorizontal)
                .frame(height: NotchMetrics.scrubberRowHeight)
                .padding(.top, NotchMetrics.expandedSectionGap)
            // View-only omits the transport row entirely; the band is sized
            // without it (expandedSurfaceSize), so the sections above fill it.
            if showsControls {
                TransportControls(
                    isPlaying: track.isPlaying,
                    enabled: controlsEnabled,
                    skipEnabled: skipControlsEnabled,
                    buttonSide: NotchMetrics.controlsHeight,
                    spacing: NotchMetrics.controlsSpacing,
                    onPrevious: { previousTapped() },
                    onPlayPause: { playPauseTapped() },
                    onNext: { nextTapped() }
                )
                .frame(maxWidth: .infinity)
                .frame(height: NotchMetrics.controlsHeight)
                .padding(.top, NotchMetrics.controlsGap)
            }
        }
        .padding(.top, NotchMetrics.expandedTopPadding)
        .padding(.bottom, NotchMetrics.expandedBottomPadding)
    }

    private var scrubber: some View {
        LiveScrubberRow(
            coordinator: coordinator,
            enabled: controlsEnabled,
            showsDuration: true,
            onScrub: { scrubbed(to: $0) }
        )
    }

    private func hudContent(_ hud: SystemHUD) -> some View {
        let presentation = HUDPresentation(hud: hud)
        return HStack(spacing: NotchMetrics.hudGap) {
            Image(systemName: presentation.iconSystemName)
                // Anchored leading inside the column, not centred: the volume
                // family steps through glyphs of different widths as the level
                // moves (HUDPresentation), and a centred glyph slides inside its
                // own column at every swap — the column exists to hold the BAR
                // still, not to re-centre the icon. The card's fused indicator
                // already anchors its glyph to the leading edge for the same reason.
                    .frame(width: NotchMetrics.hudIconColumnWidth, alignment: .leading)
                    // The slider beside it is the accessibility element and carries the
                    // label; unhidden, the glyph makes VoiceOver read the symbol's name
                    // before the control it decorates.
                    .accessibilityHidden(true)
                    .symbolReplace(on: presentation.iconSystemName)
            HUDLevelSlider(kind: hud.kind, value: presentation.value, onChange: { hudSliderMoved(to: $0) }, onRelease: { hudSliderReleased() },
                           isHovered: displayPolicy.pointerInside)
        }
        .padding(.horizontal, NotchMetrics.contentPaddingHorizontal)
    }
}

/// The live activity: the cover on the slit's left, the waveform on its right,
/// the slit itself left black between them. Its own view because it reads the
/// live snapshot — the cover follows the track while the notch stays closed — and
/// that snapshot ticks once a second: read in the notch's body, the tick would
/// rebuild the whole surface.
@MainActor
private struct NotchLiveActivity: View {
    let coordinator: Coordinator
    let size: CGSize
    let slitWidth: CGFloat

    var body: some View {
        let track = coordinator.nowPlaying
        let wing = NotchMetrics.liveContentWidth(totalWidth: size.width, slitWidth: slitWidth)
        let side = ArtworkSize.liveSide(height: size.height, availableWidth: wing)
        HStack(spacing: 0) {
            ArtworkView(side: side, cornerRadius: side / 5)
                .frame(width: wing)
            Color.clear.frame(width: slitWidth + 2 * NotchMetrics.cameraGap)
            WaveformGlyph(animating: track?.isPlaying ?? false)
                .frame(width: wing)
        }
        .frame(width: size.width, height: size.height)
        .environment(\.layoutDirection, .leftToRight)
        .artworkImage(from: track?.artworkData)
        .artworkAccent(from: track?.artworkData)
        .environment(\.surfaceIsShown, true)
    }
}

/// The content transition's two ends: drifted up toward the slit, slightly
/// smaller and blurred, and transparent; then in place and sharp.
private struct NotchContentArrival: ViewModifier {
    let progress: Double

    func body(content: Content) -> some View {
        content
            .scaleEffect(0.92 + 0.08 * progress, anchor: .top)
            .offset(y: -6 * (1 - progress))
            .blur(radius: 6 * (1 - progress))
            .opacity(progress)
    }
}
