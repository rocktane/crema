import SwiftUI

struct NowPlayingSettingsView: View {
    let core: AppCore
    @AppStorage(Preferences.reactiveNowPlayingKey) private var reactive = Preferences.defaultReactiveNowPlaying
    @AppStorage(Preferences.showsPlaybackControlsKey) private var showsControls = Preferences.defaultShowsPlaybackControls
    @AppStorage(Preferences.includesBrowserMediaKey) private var includesBrowsers = Preferences.defaultIncludesBrowserMedia
    @AppStorage(Preferences.showsWaveformKey) private var showsWaveform = Preferences.defaultShowsWaveform
    @AppStorage(Preferences.playerClickKey) private var playerClick: PlayerClickAction = .doNothing
    @AppStorage(Preferences.notchArtworkSizeKey) private var notchSize: ArtworkSize = .medium
    @AppStorage(Preferences.cardArtworkSizeKey) private var cardSize: ArtworkSize = .medium
    @AppStorage(Preferences.showsLiveActivityKey) private var showsLiveActivity = Preferences.defaultShowsLiveActivity
    @AppStorage(Preferences.notificationDurationKey) private var notificationDuration = Preferences.defaultNotificationDuration
    @AppStorage(Preferences.hoverExitLingerKey) private var hoverExitLinger = Preferences.defaultHoverExitLinger

    var body: some View {
        Form {
            // The degradation this tab states: with nothing reporting, every switch
            // below configures a surface that never appears, and without it here the
            // menu would be the only place saying so. Same shape the Indicators tab
            // gives the neighbour integration, and the footer names the channel rather
            // than a fault — the resting case is nobody playing anything.
            //
            // `isActive` is safe to read from a Form body, unlike the readings behind
            // the menu: it is a guarded mirror written only on a chain selection edge
            // (NowPlayingMonitor), so it invalidates this pane when the answer
            // changes and never on a track tick.
            Section {
                LabeledContent {
                    Text(core.nowPlayingMonitor.isActive
                        ? String(localized: "settings.nowPlaying.source.reporting", defaultValue: "Working")
                        : String(localized: "settings.nowPlaying.source.notReporting", defaultValue: "No answer"))
                        .foregroundStyle(core.nowPlayingMonitor.isActive ? .primary : .secondary)
                } label: {
                    Text(String(localized: "settings.nowPlaying.source", defaultValue: "Now Playing info"))
                }
            } footer: {
                Text(String(
                    localized: "settings.nowPlaying.source.footer",
                    defaultValue: "Crema asks macOS what’s playing. With no answer, the player stays hidden and the options below have no effect."
                ))
                .settingsFootnote()
            }

            Section {
                Toggle(isOn: $reactive) {
                    Text(String(localized: "settings.nowPlaying.reactive", defaultValue: "Show the player automatically"))
                }
                .onChange(of: reactive) { _, new in core.setReactiveNowPlaying(new) }
            } footer: {
                Text(String(
                    localized: "settings.nowPlaying.reactive.footer",
                    defaultValue: "The player appears on its own when a track changes or playback starts. Turn this off to keep it hidden until you open it."
                ))
                .settingsFootnote()
            }

            Section {
                Picker(selection: $notificationDuration) {
                    ForEach(Preferences.notificationDurationChoices, id: \.self) { seconds in
                        Text(Self.secondsLabel(seconds)).tag(seconds)
                    }
                } label: {
                    Text(String(localized: "settings.nowPlaying.notificationDuration", defaultValue: "Notification duration"))
                }
                .disabled(!reactive)
                .onChange(of: notificationDuration) { _, new in core.setNotificationDuration(new) }
                Picker(selection: $hoverExitLinger) {
                    ForEach(Preferences.hoverExitLingerChoices, id: \.self) { seconds in
                        Text(Self.secondsLabel(seconds)).tag(seconds)
                    }
                } label: {
                    Text(String(localized: "settings.nowPlaying.hoverExitLinger", defaultValue: "Stays open after the pointer leaves"))
                }
                .onChange(of: hoverExitLinger) { _, new in core.setHoverExitLinger(new) }
            } footer: {
                Text(String(
                    localized: "settings.nowPlaying.timing.footer",
                    // swiftlint:disable:next line_length - one line, so check-catalog.py reads the defaultValue
                    defaultValue: "How long the player shows when a track changes, and how long it stays once the pointer has left it. Pointing at the notch opens the player."
                ))
                .settingsFootnote()
            }

            Section {
                Picker(selection: $playerClick) {
                    Text(String(localized: "settings.nowPlaying.click.none", defaultValue: "Do nothing")).tag(PlayerClickAction.doNothing)
                    Text(String(localized: "settings.nowPlaying.click.settings", defaultValue: "Open Crema settings")).tag(PlayerClickAction.settings)
                    Text(String(localized: "settings.nowPlaying.click.player", defaultValue: "Open the playing app")).tag(PlayerClickAction.player)
                } label: {
                    Text(String(localized: "settings.nowPlaying.click", defaultValue: "Clicking the player"))
                }
                artworkPicker(String(localized: "settings.nowPlaying.artwork.notch", defaultValue: "Notch cover size"), selection: $notchSize)
                artworkPicker(String(localized: "settings.nowPlaying.artwork.card", defaultValue: "Card cover size"), selection: $cardSize)
            }

            Section {
                Toggle(isOn: $showsLiveActivity) {
                    Text(String(localized: "settings.nowPlaying.liveActivity", defaultValue: "Show the cover and waveform around the notch"))
                }
                .onChange(of: showsLiveActivity) { _, new in core.setShowsLiveActivity(new) }
            } footer: {
                Text(String(
                    localized: "settings.nowPlaying.liveActivity.footer",
                    defaultValue: "While music plays, the closed notch widens to show the cover on its left and the waveform on its right."
                ))
                .settingsFootnote()
            }

            Section {
                Toggle(isOn: $showsControls) {
                    Text(String(localized: "settings.nowPlaying.controls", defaultValue: "Show playback controls"))
                }
                .onChange(of: showsControls) { _, new in core.setShowsPlaybackControls(new) }
            } footer: {
                Text(String(
                    localized: "settings.nowPlaying.controls.footer",
                    defaultValue: "When this is off, the player shows only the cover, the title and the progress bar, with no play or skip buttons."
                ))
                .settingsFootnote()
            }

            Section {
                Toggle(isOn: $showsWaveform) {
                    Text(String(localized: "settings.nowPlaying.waveform", defaultValue: "Show the waveform animation"))
                }
            }

            Section {
                Toggle(isOn: $includesBrowsers) {
                    Text(String(localized: "settings.nowPlaying.browsers", defaultValue: "Include browser media"))
                }
                .onChange(of: includesBrowsers) { _, new in core.setIncludesBrowserMedia(new) }
            } footer: {
                Text(String(
                    localized: "settings.nowPlaying.browsers.footer",
                    // swiftlint:disable:next line_length - one line, so check-catalog.py reads the defaultValue
                    defaultValue: "Includes music playing in Safari, Chrome, and other browsers. This can make the player appear for videos that start playing on their own on websites."
                ))
                .settingsFootnote()
            }
        }
        .formStyle(.grouped)
    }

    private func artworkPicker(_ title: String, selection: Binding<ArtworkSize>) -> some View {
        Picker(selection: selection) {
            Text(String(localized: "settings.nowPlaying.artwork.small", defaultValue: "Small")).tag(ArtworkSize.small)
            Text(String(localized: "settings.nowPlaying.artwork.medium", defaultValue: "Medium")).tag(ArtworkSize.medium)
            Text(String(localized: "settings.nowPlaying.artwork.large", defaultValue: "Large")).tag(ArtworkSize.large)
        } label: {
            Text(title)
        }
        .pickerStyle(.segmented)
    }

    /// A duration as the pickers show it: "Immediately" for none, seconds otherwise.
    private static func secondsLabel(_ seconds: Double) -> String {
        guard seconds > 0 else {
            return String(localized: "settings.nowPlaying.seconds.none", defaultValue: "Immediately")
        }
        let value = seconds.formatted(.number.precision(.fractionLength(0...1)))
        return String(localized: "settings.nowPlaying.seconds", defaultValue: "\(value) s")
    }
}
