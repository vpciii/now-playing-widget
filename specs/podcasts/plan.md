# Plan: Podcasts in the widget and menu

- **Status:** Implemented
- **Date:** 2026-12-19
- **Author:** Claude (draft); approved by the owner 2026-12-19
- **Spec:** ./spec.md
- **Related ADRs:** ADR-0001, ADR-0003

> Editable while `Draft` / `Under review` / `Approved`; freezes with its
> spec.

## Approach

One new long-running process, the **podcast watcher**: a Swift script
the host app starts through Xcode's `swift` interpreter at launch and
keeps running, as the *queue source* is run today (ADR-0001, ADR-0003).

- It registers for MediaRemote now-playing notifications. On start and
  on every notification it reads the now-playing app, playing state,
  now-playing info and the first two queue items, and prints **one JSON
  line** to stdout.
- It reads **commands from stdin**, one number per line (2 play/pause,
  4 skip forward, 5 skip back), and sends each with
  `MRMediaRemoteSendCommand`. Starting the interpreter per press would
  take about 2 s, measured, so presses go to the running process.
- If it exits, the host app restarts it after 5 s, then 30 s, then every
  5 minutes, and logs each failure. While it is down, podcasts show as
  "not playing" and Music is unaffected.

The host app turns each line into a podcast reading in the core
package and decides which player the *snapshot* follows:

- If the watcher's latest line says Podcasts is the now-playing app and
  it is playing or paused, the *snapshot* follows Podcasts.
- Otherwise it follows Music exactly as today.

The *snapshot* gains a `player` field (`music` / `podcasts`, missing
reads as `music`). `WidgetLayout` and `MenuBarMenu` choose icons,
titles and the like control from it. The widget's control intents are
unchanged: they relay back / playpause / next, and the host app routes
the press to AppleScript or to the watcher by the current *snapshot*'s
player. The widget's artwork click and the menu's title open the app
named by the player.

## Components touched

- `App/Resources/podcast-watcher.swiftscript` — new: the watcher.
- `App/PodcastWatcher.swift` — new: starts, feeds and restarts the
  process; hands parsed lines to the coordinator; sends commands.
- `App/NowPlayingCoordinator.swift` — chooses the player, publishes
  podcast snapshots, routes commands by player.
- `App/NowPlayingApp.swift` — `MusicApp.bringForward` becomes "bring
  the snapshot's player forward".
- Core: `Snapshot` (`player`), new `PodcastReading` and
  `PodcastLineParser`, `SnapshotBuilder` (podcast input), `WidgetLayout`
  and `MenuBarMenu` (podcast icons, titles, no like),
  `PlayerCommand.mediaRemoteCommand`, `CommandRoute`, `Player` with the
  bundle to open, `ArtworkTemplate` (Podcasts' artwork URLs are
  templates such as `{w}x{h}bb.{f}`; filled as 600×600 JPEG).
- `Widget/NowPlayingWidget.swift` — none expected beyond rendering the
  layout it is given.
- `docs/architecture.md`, `docs/glossary.md` (*podcast watcher*,
  *episode*), README.

## Data model changes

`snapshot.json` gains `"player": "music" | "podcasts"`. Files without it
read as `music`, so an installed widget keeps working across the update.
For podcasts, `current` holds the episode title, the show as `artist`
and the release date as `album`.

Watcher line (internal contract, one per change):

```
{"app": "com.apple.podcasts" | "<other bundle>" | null,
 "playing": true | false,
 "title", "artist", "album", "artworkURL"?, "duration"?, "elapsed"?,
 "timestamp"? (ISO-8601),
 "queue": [{"title", "artist", "album", "artworkURL"?}, ...]}
```

## Risks

1. **The private route closes** (ADR-0003). Podcasts stop showing; Music
   keeps working. Accepted.
2. **The watcher dies or hangs.** Restart with backoff; a hung watcher
   (no line for a play state change) is not detected in this plan.
3. **Idle cost of the watcher.** Measured in task 2: CPU negligible,
   about 230 MB of memory for the interpreter while the app runs.
4. **Both apps playing.** MediaRemote names one now-playing app; that
   one wins (spec non-goal). Music's own notifications still trigger
   Music refreshes, which then defer to the podcast if it is the
   now-playing app.

## Test strategy

Core tests for every success criterion (`P-SC-n`), with the watcher's
lines as fixtures taken from the spike output. The process handling
and the MediaRemote calls are checked on the owner's Mac.

## Tasks

1. **Core model** `[x]` — `player` in the snapshot, podcast reading and line
   parser, builder, layout and menu changes, command mapping. Tests for
   P-SC-1 to P-SC-8, P-SC-10, P-SC-11. `swift test` passes (owner's
   Mac, 2026-12-19).
2. **Watcher script and process** `[x]` — the script, `PodcastWatcher`,
   restart with backoff, logging. On the Mac: a line per pause, play
   and episode change; idle CPU measured.
   - [x] Lines for pause, play and three episode changes, each within
         about 0.3 s (owner's Mac, 2026-12-19). One change can give 2 to
         4 identical lines over about 2 s; task 3 ignores a line that
         repeats the last apart from position.
   - [x] Idle CPU and memory of the watcher (owner's Mac, 2026-12-19,
         after a few minutes): 0.0 % CPU and 0.46 s of CPU in total, but
         about 230 MB resident, almost all of it the `swift` interpreter
         (`swift-frontend -interpret`). A compiled watcher would be far
         smaller but is refused by MediaRemote's signature check
         (ADR-0001). **Accepted by the owner, 2026-12-19.**
   - [x] Back to Music once Music plays (checked in task 3)
3. **Wire it up** `[x]` — coordinator chooses the player, routes commands,
   brings the right app forward. On the Mac: the widget and menu show
   and control a podcast; switching back to Music works; P-R-9 measured.
   Owner confirmed 2026-12-19; P-R-9 judged by eye ("within a few
   seconds"), not timed.
4. **Close out** `[x]` — docs, README, delete `spikes/podcasts`, spec
   marked `Implemented` once the owner confirms.
