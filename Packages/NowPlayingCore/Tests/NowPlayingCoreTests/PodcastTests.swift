import Foundation
import Testing
@testable import NowPlayingCore

private let now = Date(timeIntervalSince1970: 1_800_000_000)
private let artwork = "https://is1-ssl.mzstatic.com/image/thumb/Podcasts211/v4/85/df/53/x/mza_1.jpg/{w}x{h}bb.{f}"

/// A watcher line shaped like the probe output on the owner's Mac, 2026-12-19.
private func line(app: String? = "com.apple.podcasts", playing: Bool = true, title: String = "Beware: the skincare sales trap",
                  artworkURL: String? = artwork, queue: [[String: String]]? = nil) -> Data {
    var object: [String: Any] = [
        "playing": playing,
        "title": title,
        "artist": "Planet Money",
        "album": "December 18, 2026",
        "duration": 2375.862857142857,
        "elapsed": 3.655,
        "timestamp": ISO8601DateFormatter().string(from: now.addingTimeInterval(-10)),
        "queue": queue ?? [
            ["title": "Beware: the skincare sales trap", "artist": "Planet Money", "album": "December 18, 2026"],
            ["title": "The History of Chartreuse w Jordan Mackay", "artist": "Bartender at Large", "album": "December 17, 2026",
             "artworkURL": "https://is1-ssl.mzstatic.com/image/thumb/Podcasts1/v4/next.jpg/{w}x{h}bb.{f}"],
        ],
    ]
    if let app { object["app"] = app }
    if let artworkURL { object["artworkURL"] = artworkURL }
    return try! JSONSerialization.data(withJSONObject: object)
}

private func podcastSnapshot(playing: Bool = true) throws -> Snapshot {
    let reading = try #require(PodcastLineParser.parse(line(playing: playing), now: now))
    return SnapshotBuilder.build(podcast: reading, now: now)
}

private final class CountingCommander: MusicCommanding {
    var sent: [PlayerCommand] = []
    func send(_ command: PlayerCommand) throws { sent.append(command) }
}

@Test("P-SC-1: a Podcasts line gives a snapshot following Podcasts with the episode, show and date unchanged")
func podcastSnapshotFields() throws {
    let snapshot = try podcastSnapshot()
    #expect(snapshot.player == .podcasts)
    #expect(snapshot.state == .playing)
    #expect(snapshot.current?.title == "Beware: the skincare sales trap")
    #expect(snapshot.current?.artist == "Planet Money")
    #expect(snapshot.current?.album == "December 18, 2026")
    #expect(try podcastSnapshot(playing: false).state == .paused)
}

@Test("P-SC-1: the position counts on from the watcher's timestamp while playing, so the stale entry is placed right")
func podcastPositionAdvances() throws {
    let reading = try #require(PodcastLineParser.parse(line(), now: now))
    #expect(abs((reading.position ?? 0) - 13.655) < 0.001)
    let snapshot = SnapshotBuilder.build(podcast: reading, now: now)
    let remaining = try #require(snapshot.expectedEndAt).timeIntervalSince(now)
    #expect(abs(remaining - (2375.862857142857 - 13.655)) < 0.001)
}

@Test("P-SC-2: a line naming another app, or none, gives no podcast reading; with Music not playing that is 'not playing'",
      arguments: ["com.apple.Safari", "com.apple.Music", nil] as [String?])
func otherAppsAreNotFollowed(app: String?) {
    #expect(PodcastLineParser.parse(line(app: app), now: now) == nil)
    #expect(SnapshotBuilder.build(music: nil, queue: .failed(reason: "x"), now: now).state == .notPlaying)
}

@Test("P-SC-3: an mzstatic.com artwork URL is used, with its size and format filled in; any other host is dropped")
func podcastArtworkPolicy() throws {
    let reading = try #require(PodcastLineParser.parse(line(), now: now))
    let url = try #require(reading.currentArtwork).url.absoluteString
    #expect(url.hasSuffix("/600x600bb.jpg"))
    #expect(url.hasPrefix("https://is1-ssl.mzstatic.com/"))
    #expect(reading.upcomingArtwork?.url.absoluteString.hasSuffix("/next.jpg/600x600bb.jpg") == true)

    let foreign = try #require(PodcastLineParser.parse(line(artworkURL: "https://example.com/art.jpg"), now: now))
    #expect(foreign.currentArtwork == nil)
    let none = try #require(PodcastLineParser.parse(line(artworkURL: nil), now: now))
    #expect(none.currentArtwork == nil)
}

@Test("P-SC-4: the second queue item is the upcoming episode; one item or a mismatched queue means unavailable")
func podcastUpcoming() throws {
    #expect(try podcastSnapshot().upcoming?.title == "The History of Chartreuse w Jordan Mackay")

    let alone = [["title": "Beware: the skincare sales trap", "artist": "Planet Money", "album": "x"]]
    let single = try #require(PodcastLineParser.parse(line(queue: alone), now: now))
    #expect(SnapshotBuilder.build(podcast: single, now: now).upcoming == nil)

    let stale = [["title": "An older episode", "artist": "", "album": ""], ["title": "Not next", "artist": "", "album": ""]]
    let mismatched = try #require(PodcastLineParser.parse(line(queue: stale), now: now))
    #expect(SnapshotBuilder.build(podcast: mismatched, now: now).upcoming == nil)
}

@Test("P-SC-5: for podcasts, play/pause sends MediaRemote command 2, with its icon and title following the state",
      arguments: [true, false])
func podcastPlayPause(playing: Bool) throws {
    let snapshot = try podcastSnapshot(playing: playing)
    #expect(CommandRoute.route(.playpause, for: snapshot.player) == .mediaRemote(2))
    let control = try #require(WidgetLayout(snapshot: snapshot).overlay?.controls.first { $0.command == .playpause })
    #expect(control.systemImage == (playing ? "pause.fill" : "play.fill"))
    #expect(MenuBarMenu.title(for: .playpause, state: snapshot.state, player: .podcasts) == (playing ? "Pause" : "Play"))
}

@Test("P-SC-6: for podcasts, back sends 5 and next sends 4 with skip icons and titles; Music keeps its track controls")
func podcastSkips() throws {
    let snapshot = try podcastSnapshot()
    #expect(CommandRoute.route(.back, for: .podcasts) == .mediaRemote(5))
    #expect(CommandRoute.route(.next, for: .podcasts) == .mediaRemote(4))
    #expect(WidgetLayout(snapshot: snapshot).overlay?.controls.map(\.systemImage)
        == ["gobackward.15", "pause.fill", "goforward.30"])
    let menu = MenuBarMenu(snapshot: snapshot)
    var titles: [String] = []
    for case .command(_, let title, _) in menu.items { titles.append(title) }
    #expect(titles == ["Skip Back 15 Seconds", "Pause", "Skip Forward 30 Seconds"])

    let music = Snapshot(state: .playing, current: Song(title: "Tetris", artist: "LPO", album: "Greatest"),
                         upcoming: nil, updatedAt: now, expectedEndAt: nil)
    #expect(WidgetLayout(snapshot: music).overlay?.controls.map(\.systemImage) == ["backward.fill", "pause.fill", "forward.fill"])
    #expect(CommandRoute.route(.back, for: .music) == .appleScript("back track"))
    #expect(CommandRoute.route(.next, for: .music) == .appleScript("next track"))
    #expect(CommandRoute.route(.playpause, for: .music) == .appleScript("playpause"))
}

@Test("P-SC-7: a podcast snapshot has no like control in the widget or the menu, and like routes nowhere")
func podcastHasNoLike() throws {
    let snapshot = try podcastSnapshot()
    #expect(WidgetLayout(snapshot: snapshot).overlay?.ratingControls.isEmpty == true)
    #expect(MenuBarMenu(snapshot: snapshot).commands == [.back, .playpause, .next])
    #expect(CommandRoute.route(.like, for: .podcasts) == .ignored)
    #expect(CommandRoute.route(.removeLike, for: .podcasts) == .ignored)
}

@Test("P-SC-8: the app to bring forward is Podcasts for a podcast snapshot and Music otherwise")
func appToBringForward() throws {
    #expect(try podcastSnapshot().player.bundleIdentifier == "com.apple.podcasts")
    #expect(Snapshot.notPlaying(at: now).player.bundleIdentifier == "com.apple.Music")
}

@Test("P-SC-10: a malformed or empty watcher line gives no podcast reading",
      arguments: ["", "not json", "{}", "{\"app\":\"com.apple.podcasts\"}", "{\"app\":\"com.apple.podcasts\",\"title\":\"\"}"])
func malformedLines(text: String) {
    #expect(PodcastLineParser.parse(Data(text.utf8), now: now) == nil)
}

@Test("P-SC-10: Music readings build snapshots following Music, with Music's commands, as before")
func musicUnaffected() throws {
    let music = MusicReading(state: .playing, title: "Tetris", artist: "LPO", album: "Greatest")
    let snapshot = SnapshotBuilder.build(music: music, queue: .failed(reason: "Operation not permitted"), now: now)
    #expect(snapshot.player == .music)
    #expect(MenuBarMenu(snapshot: snapshot).commands == [.back, .playpause, .next, .like])
    let commander = CountingCommander()
    try CommandDispatcher.handle(notificationName: PlayerCommand.next.notificationName, commander: commander)
    #expect(commander.sent == [.next])
}

@Test("P-SC-11: a snapshot file written before podcasts existed reads as following Music")
func oldSnapshotReadsAsMusic() throws {
    let old = Data("""
        {"current":{"album":"Greatest","artist":"LPO","title":"Tetris"},"rating":"liked",\
        "state":"playing","updatedAt":"2026-11-19T12:00:00Z"}
        """.utf8)
    let snapshot = try Snapshot.decode(old)
    #expect(snapshot.player == .music)
    #expect(snapshot.rating == .liked)
}

@Test("P-SC-11: the player survives writing and reading the snapshot file")
func playerRoundTrips() throws {
    // Dates are stored to the second, so compare what does not change.
    let snapshot = try podcastSnapshot()
    let read = try Snapshot.decode(snapshot.encoded())
    #expect(read.player == .podcasts)
    #expect(read.current == snapshot.current)
    #expect(read.upcoming == snapshot.upcoming)
}

@Test("A line that repeats the last one apart from time passing is a repeat; a skip, pause or new episode is not")
func repeatedLines() throws {
    let first = try #require(PodcastLineParser.parse(line(), now: now))
    var same = first
    same.position = (first.position ?? 0) + 1.5
    #expect(same.isRepeat(of: first, after: 1.5))

    var skipped = first
    skipped.position = (first.position ?? 0) + 31.5
    #expect(!skipped.isRepeat(of: first, after: 1.5))
    var back = first
    back.position = (first.position ?? 0) - 13.5
    #expect(!back.isRepeat(of: first, after: 1.5))

    var paused = same
    paused.playing = false
    #expect(!paused.isRepeat(of: first, after: 1.5))
    var other = same
    other.title = "By Any Means"
    #expect(!other.isRepeat(of: first, after: 1.5))
}

@Test("A reading advanced in time moves its position on only while playing")
func advancedReading() throws {
    let playing = try #require(PodcastLineParser.parse(line(), now: now))
    #expect(playing.advanced(by: 5).position == (playing.position ?? 0) + 5)
    let paused = try #require(PodcastLineParser.parse(line(playing: false), now: now))
    #expect(paused.advanced(by: 5).position == paused.position)
}
