import Foundation

/// Which app the widget and menu follow (podcasts spec).
public enum Player: String, Codable, Sendable {
    case music
    case podcasts

    /// The app to bring forward when the artwork or the menu's title is
    /// clicked (P-R-8).
    public var bundleIdentifier: String {
        switch self {
        case .music: "com.apple.Music"
        case .podcasts: "com.apple.podcasts"
        }
    }
}

/// What the podcast watcher reports about a Podcasts episode right now.
/// Only exists while Podcasts is the app macOS reports as now playing
/// (P-R-2).
public struct PodcastReading: Equatable, Sendable {
    public var playing: Bool
    /// The episode title.
    public var title: String
    /// The show.
    public var artist: String
    /// The release date, as Podcasts reports it.
    public var album: String
    public var artworkURL: String?
    public var duration: TimeInterval?
    /// Where playback is, worked out for the moment the line was parsed.
    public var position: TimeInterval?
    /// Item 0 is the current episode, as with Music's queue.
    public var queue: [QueueItem]

    public init(playing: Bool, title: String, artist: String, album: String, artworkURL: String? = nil,
                duration: TimeInterval? = nil, position: TimeInterval? = nil, queue: [QueueItem] = []) {
        self.playing = playing
        self.title = title
        self.artist = artist
        self.album = album
        self.artworkURL = artworkURL
        self.duration = duration
        self.position = position
        self.queue = queue
    }

    /// The same reading in the shape the snapshot builder takes for Music.
    /// Episodes have no rating (P-R-7).
    public var asMusicReading: MusicReading {
        MusicReading(state: playing ? .playing : .paused, title: title, artist: artist, album: album,
                     duration: duration, position: position, rating: .none)
    }

    public var queueResult: QueueResult { .items(queue) }

    /// The same reading `seconds` later: the position moves on while
    /// playing.
    public func advanced(by seconds: TimeInterval) -> PodcastReading {
        var later = self
        if playing, let position { later.position = position + max(0, seconds) }
        return later
    }

    /// Whether this reading, taken `seconds` after `previous`, says nothing
    /// new. Podcasts reports one change as a burst of identical lines over a
    /// couple of seconds (measured 2026-12-19), and each would reload the
    /// widget. A skip within the episode is not a repeat, because the
    /// widget's stale entry depends on the position.
    public func isRepeat(of previous: PodcastReading, after seconds: TimeInterval) -> Bool {
        var mine = self, theirs = previous.advanced(by: seconds)
        let drift = abs((mine.position ?? 0) - (theirs.position ?? 0))
        mine.position = nil
        theirs.position = nil
        return mine == theirs && drift < Self.repeatTolerance
    }

    /// How far the position may differ from where it should be for a line
    /// still to count as a repeat. Skips are 15 s or more.
    public static let repeatTolerance: TimeInterval = 2

    /// The episode's artwork, if its URL passes the artwork policy (P-R-3).
    public var currentArtwork: ApprovedArtworkURL? {
        ArtworkURLPolicy.approve(ArtworkTemplate.fill(artworkURL))
    }

    /// The next episode's artwork, if there is a next episode and its URL
    /// passes the artwork policy.
    public var upcomingArtwork: ApprovedArtworkURL? {
        ArtworkURLPolicy.approve(ArtworkTemplate.fill(
            SnapshotBuilder.upcomingItem(after: asMusicReading, in: queueResult)?.artworkURL))
    }
}

/// Podcasts reports artwork URLs as templates such as
/// `…/{w}x{h}bb.{f}`; the size and format have to be filled in before the
/// image can be downloaded.
public enum ArtworkTemplate {
    public static func fill(_ string: String?) -> String? {
        guard let string else { return nil }
        let side = String(ArtworkFile.maxPixelSize)
        return string
            .replacingOccurrences(of: "{w}", with: side)
            .replacingOccurrences(of: "{h}", with: side)
            .replacingOccurrences(of: "{f}", with: "jpg")
    }
}

/// Turns one line from the podcast watcher into a reading. The watcher
/// prints one JSON object per change:
///
/// ```
/// {"app": "com.apple.podcasts" | "<other bundle>" | null, "playing": Bool,
///  "title", "artist", "album", "artworkURL"?, "duration"?, "elapsed"?,
///  "timestamp"? (ISO-8601), "queue": [{"title","artist","album","artworkURL"?}]}
/// ```
public enum PodcastLineParser {
    private struct Line: Decodable {
        var app: String?
        var playing: Bool?
        var title: String?
        var artist: String?
        var album: String?
        var artworkURL: String?
        var duration: Double?
        var elapsed: Double?
        var timestamp: Date?
        var queue: [QueueItem]?
    }

    /// The reading, or nil when the line is malformed, names an app other
    /// than Podcasts, or has no episode title (P-R-2, P-R-10).
    public static func parse(_ data: Data, now: Date) -> PodcastReading? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let line = try? decoder.decode(Line.self, from: data),
              line.app == Player.podcasts.bundleIdentifier,
              let title = line.title, !title.isEmpty
        else { return nil }
        let playing = line.playing ?? false
        var position = line.elapsed
        if playing, let elapsed = line.elapsed, let at = line.timestamp {
            position = elapsed + max(0, now.timeIntervalSince(at))
        }
        return PodcastReading(playing: playing, title: title, artist: line.artist ?? "", album: line.album ?? "",
                              artworkURL: line.artworkURL, duration: line.duration, position: position,
                              queue: line.queue ?? [])
    }
}

/// Where a control press goes for the player the snapshot follows.
public enum CommandRoute: Equatable, Sendable {
    /// A statement for Music's AppleScript interface.
    case appleScript(String)
    /// A private MediaRemote command number, sent by the podcast watcher.
    case mediaRemote(UInt32)
    /// Nothing to send: the control does not apply to this player.
    case ignored

    public static func route(_ command: PlayerCommand, for player: Player) -> CommandRoute {
        switch player {
        case .music:
            return .appleScript(command.appleScriptCommand)
        case .podcasts:
            guard let number = command.mediaRemoteCommand else { return .ignored }
            return .mediaRemote(number)
        }
    }
}

extension PlayerCommand {
    /// The MediaRemote command for Podcasts, measured on the owner's Mac on
    /// 2026-12-19: 2 toggles play/pause, 4 skips forward 30 s, 5 skips back
    /// 15 s. Episodes have no like (P-R-5 to P-R-7).
    public var mediaRemoteCommand: UInt32? {
        switch self {
        case .playpause: 2
        case .next: 4
        case .back: 5
        case .like, .removeLike: nil
        }
    }
}

extension SnapshotBuilder {
    /// A snapshot for a Podcasts episode, built the same way as Music's and
    /// marked as following Podcasts (P-R-1, P-R-4).
    public static func build(podcast: PodcastReading, now: Date,
                             currentArtworkFile: String? = nil, upcomingArtworkFile: String? = nil) -> Snapshot {
        var snapshot = build(music: podcast.asMusicReading, queue: podcast.queueResult, now: now,
                             currentArtworkFile: currentArtworkFile, upcomingArtworkFile: upcomingArtworkFile)
        snapshot.player = .podcasts
        return snapshot
    }
}
