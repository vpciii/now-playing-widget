import Foundation
import Testing
@testable import NowPlayingCore

private let now = Date(timeIntervalSince1970: 1_800_000_000)

private func snapshot(_ state: PlayerState, rating: Rating = .none, artwork: String? = nil) -> Snapshot {
    Snapshot(state: state,
             current: state == .notPlaying ? nil
                 : Song(title: "Tetris", artist: "LPO", album: "Greatest", artworkFile: artwork),
             upcoming: nil, updatedAt: now, expectedEndAt: nil, rating: rating)
}

private final class CountingCommander: MusicCommanding {
    var sent: [PlayerCommand] = []
    func send(_ command: PlayerCommand) throws { sent.append(command) }
}

private func titles(_ menu: MenuBarMenu) -> [PlayerCommand: String] {
    var titles: [PlayerCommand: String] = [:]
    for case .command(let command, let title, _) in menu.items { titles[command] = title }
    return titles
}

@Test("MB-SC-1: while playing or paused the menu offers back, play/pause, next and like, in the widget's order",
      arguments: [PlayerState.playing, .paused])
func menuOffersControls(state: PlayerState) {
    #expect(MenuBarMenu(snapshot: snapshot(state)).commands == [.back, .playpause, .next, .like])
}

@Test("MB-SC-2, MB-SC-3: each menu command issues exactly one command to Music, the same one the widget's control issues, with its icon",
      arguments: [Rating.none, .liked])
func menuCommandsMatchWidget(rating: Rating) throws {
    let snap = snapshot(.playing, rating: rating)
    let overlay = try #require(WidgetLayout(snapshot: snap).overlay)
    let menu = MenuBarMenu(snapshot: snap)
    #expect(menu.commands == (overlay.controls + overlay.ratingControls).map(\.command))
    let icons = menu.items.compactMap { item -> String? in
        guard case .command(_, _, let systemImage) = item else { return nil }
        return systemImage
    }
    #expect(icons == (overlay.controls + overlay.ratingControls).map(\.systemImage))

    for command in menu.commands {
        let commander = CountingCommander()
        try CommandDispatcher.handle(notificationName: command.notificationName, commander: commander)
        #expect(commander.sent == [command])
    }
}

@Test("MB-SC-2: the menu offers its commands when the queue source has failed")
func menuIndependentOfQueueSource() {
    let music = MusicReading(state: .playing, title: "Tetris", artist: "LPO", album: "Greatest")
    let failed = SnapshotBuilder.build(music: music, queue: .failed(reason: "Operation not permitted"), now: now)
    #expect(MenuBarMenu(snapshot: failed).commands == [.back, .playpause, .next, .like])
}

@Test("MB-SC-3: play/pause and like are titled by what choosing them will do")
func menuTitlesSayWhatHappens() {
    #expect(titles(MenuBarMenu(snapshot: snapshot(.playing)))[.playpause] == "Pause")
    #expect(titles(MenuBarMenu(snapshot: snapshot(.paused)))[.playpause] == "Play")
    #expect(titles(MenuBarMenu(snapshot: snapshot(.playing, rating: .none)))[.like] == "Like")
    let liked = MenuBarMenu(snapshot: snapshot(.playing, rating: .liked))
    #expect(liked.commands.contains(.removeLike))
    #expect(titles(liked)[.removeLike] == "Remove Like")
}

@Test("MB-SC-4: with nothing playing, or no snapshot yet, the menu says so and offers no controls")
func notPlayingMenuHasNoControls() {
    for menu in [MenuBarMenu(snapshot: snapshot(.notPlaying)), MenuBarMenu(snapshot: nil)] {
        #expect(menu.commands.isEmpty)
        #expect(menu.items.first == .info(WidgetLayout.notPlayingText))
    }
}

@Test("MB-SC-5, MB-SC-7: the menu names the current song, as an item that can be chosen, and its artist, and marks it paused")
func menuNamesTheSong() {
    #expect(Array(MenuBarMenu(snapshot: snapshot(.playing)).items.prefix(2)) == [.song("Tetris", artworkFile: nil), .info("LPO — Greatest")])
    #expect(MenuBarMenu(snapshot: snapshot(.paused)).items.first == .song("Paused: Tetris", artworkFile: nil))
}

@Test("MB-SC-8: the song line carries the current song's artwork when there is one, and none otherwise",
      arguments: [ArtworkFile.current, nil] as [String?])
func songLineCarriesArtwork(artwork: String?) {
    #expect(MenuBarMenu(snapshot: snapshot(.playing, artwork: artwork)).items.first
        == .song("Tetris", artworkFile: artwork))
}

@Test("MB-SC-6: Quit is always the last item", arguments: [PlayerState.playing, .paused, .notPlaying])
func quitIsLast(state: PlayerState) {
    #expect(MenuBarMenu(snapshot: snapshot(state)).items.last == .quit)
}
