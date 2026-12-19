import Foundation

/// What the menu bar item's menu shows for a snapshot, decided here so it can
/// be tested without AppKit. The app renders exactly these items in order.
///
/// It offers the widget's controls, so Music can be controlled while the
/// widget is hidden behind windows (menu bar controls spec).
public struct MenuBarMenu: Equatable, Sendable {
    public enum Item: Equatable, Sendable {
        /// A line of text that cannot be chosen: the artist and album, or
        /// "Not playing".
        case info(String)
        /// The current song's title, with its artwork file (a name in the
        /// shared container) when there is one. Choosing it brings the
        /// snapshot's player to the front, like clicking the widget's artwork
        /// (MB-R-7, MB-R-8, P-R-8).
        case song(String, artworkFile: String?)
        /// Sends one command to the player, the same one the widget's control
        /// sends.
        case command(PlayerCommand, title: String, systemImage: String)
        case separator
        case quit
    }

    public var items: [Item]

    public init(snapshot: Snapshot?) {
        guard let snapshot, snapshot.state != .notPlaying, let song = snapshot.current else {
            // Like the widget, no controls when nothing is playing (MB-R-4).
            items = [.info(WidgetLayout.notPlayingText), .separator, .quit]
            return
        }
        // The same layout model the widget draws from, so the menu offers the
        // same commands with the same icons (MB-R-2, MB-R-3).
        let overlay = WidgetLayout(snapshot: snapshot).overlay
        var items: [Item] = []
        items.append(.song(snapshot.state == .paused ? "Paused: \(song.title)" : song.title,
                           artworkFile: song.artworkFile))
        let byline = [song.artist, song.album].filter { !$0.isEmpty }.joined(separator: " — ")
        if !byline.isEmpty { items.append(.info(byline)) }
        items.append(.separator)
        for control in (overlay?.controls ?? []) + (overlay?.ratingControls ?? []) {
            items.append(.command(control.command,
                                  title: Self.title(for: control.command, state: snapshot.state,
                                                    player: snapshot.player),
                                  systemImage: control.systemImage))
        }
        items.append(.separator)
        items.append(.quit)
        self.items = items
    }

    /// The menu item's title says what choosing it will do.
    public static func title(for command: PlayerCommand, state: PlayerState, player: Player = .music) -> String {
        switch command {
        case .back: player == .podcasts ? "Skip Back 15 Seconds" : "Back"
        case .next: player == .podcasts ? "Skip Forward 30 Seconds" : "Next"
        case .playpause: state == .playing ? "Pause" : "Play"
        case .like: "Like"
        case .removeLike: "Remove Like"
        }
    }

    /// The commands the menu currently offers, in order.
    public var commands: [PlayerCommand] {
        items.compactMap { item -> PlayerCommand? in
            guard case .command(let command, _, _) = item else { return nil }
            return command
        }
    }
}
