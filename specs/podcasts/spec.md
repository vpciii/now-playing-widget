# Spec: Podcasts in the widget and menu

- **Status:** Implemented
- **Date:** 2026-12-17
- **Author:** Claude (draft), at the owner's request 2026-12-16;
  approved by the owner 2026-12-17; implemented 2026-12-19
- **Related specs:** [Now Playing desktop widget](../now-playing-widget/spec.md)
  (frozen; lists podcasts as a non-goal),
  [Menu bar controls](../menu-bar-controls/spec.md)
- **Related ADRs:** ADR-0001, ADR-0003

> Editable while `Draft` / `Under review` / `Approved`; freezes once the
> PR that marks it `Implemented` merges. Ids carry the `P-` prefix.
> Nothing is built until the owner approves this spec.

## Problem

The widget and the menu bar item follow the Music app only. When the
owner listens to a podcast in Apple's Podcasts app, both say "Not
playing" and offer no controls.

## What was found on the owner's Mac (2026-12-17)

- **The *queue source* sees podcasts.** Run while Podcasts played an
  episode and Music did not, it returned one item: title "Ethical
  Schema", artist "The Truth" (the show), album "December 17, 2026"
  (the release date), and an artwork URL on `mzstatic.com`, which the
  artwork policy already allows.
- **No next episode came back.** Not yet known whether Podcasts' Up Next
  was empty at the time or Podcasts does not publish its queue.
- **Play/pause works over private MediaRemote.**
  `MRMediaRemoteSendCommand` with command 2 (toggle play/pause), run
  through the same `swift` interpreter, paused the episode.
- **Podcasts is assumed to have no AppleScript dictionary** and to post
  no track-change notification like Music's. Not checked.

## Goals

1. While Podcasts plays or is paused, the widget and the menu show the
   episode, its show and its artwork, as they do for a song.
2. The owner can play/pause and skip within the episode from the widget
   and the menu.
3. Music keeps working exactly as it does now.

## Non-goals

- Players other than Music and Podcasts.
- Liking, rating or saving episodes.
- Episode descriptions, chapters or playback speed.
- Choosing which player to follow when both are playing: the one macOS
  reports as now playing wins.

## Requirements

Terms in *italics* are defined in `docs/glossary.md`.

- **P-R-1 (MUST)** While Podcasts is the app macOS reports as now
  playing, and is playing or paused, the widget and the menu show the
  episode title in place of the song title, the show in place of the
  artist, and the release date in place of the album, as the *queue
  source* reports them.
- **P-R-2 (MUST)** Only Podcasts is followed this way. Anything else
  macOS reports as now playing (a browser, another app) is shown as
  "not playing", as today.
- **P-R-3 (MUST)** The episode artwork fills the widget as a song's
  does, under the same artwork policy (widget spec R-10).
- **P-R-4 (MUST)** The upcoming item shows the next episode when the
  *queue source* returns one, and "up next unavailable" otherwise. It is
  never inferred (widget spec R-6).
- **P-R-5 (MUST)** The play/pause control toggles Podcasts, and its icon
  and menu title show which it will do (as widget spec R-20, MB-R-3).
- **P-R-6 (MUST)** For podcasts, back skips back and next skips forward
  within the episode, by the amounts Podcasts itself uses. Their icons
  say so (the skip-back and skip-forward symbols, not the track ones).
- **P-R-7 (MUST NOT)** No like control is shown for podcasts.
- **P-R-8 (MUST)** Clicking the widget's artwork or the menu's title
  brings Podcasts forward, not Music.
- **P-R-9 (SHOULD)** A change of episode, or between playing and
  paused, shows within 5 seconds.
- **P-R-10 (MUST)** When the *queue source* fails, podcasts show as
  "not playing"; Music playback is unaffected (widget spec R-5, R-18).
- **P-R-11 (MUST)** Music playback behaves exactly as before: every
  existing test still passes unchanged.

## Success criteria

- **P-SC-1** — A podcast reading from Podcasts gives a *snapshot* marked
  as Podcasts, with the episode, show and date as title, artist and
  album, unchanged. (P-R-1)
- **P-SC-2** — A watcher line naming any app other than Podcasts, or no
  app, gives no podcast reading; with Music not playing, the *snapshot*
  is "not playing". (P-R-2)
- **P-SC-3** — A podcast's artwork URL goes through the artwork policy:
  an `mzstatic.com` URL is used, any other is dropped. (P-R-3)
- **P-SC-4** — With a second queue item the *snapshot*'s upcoming item
  is that episode; with one item or a failed queue it is unavailable.
  (P-R-4)
- **P-SC-5** — For a podcast *snapshot*, play/pause sends MediaRemote
  command 2, and its icon and menu title follow playing or paused.
  (P-R-5)
- **P-SC-6** — For a podcast *snapshot*, back sends command 5 and next
  sends command 4, shown with the 15-second back and 30-second forward
  icons and titles; a Music *snapshot* keeps the track icons and
  AppleScript commands. (P-R-6)
- **P-SC-7** — A podcast *snapshot* has no like control in the widget
  layout or the menu. (P-R-7)
- **P-SC-8** — The app to bring forward is Podcasts for a podcast
  *snapshot* and Music otherwise. (P-R-8)
- **P-R-9** is measured on the owner's Mac, not tested.
- **P-SC-10** — A watcher that fails, exits or prints a malformed line
  leaves no podcast reading, and Music readings build *snapshots*
  exactly as before. (P-R-10)
- **P-SC-11** — A *snapshot* file written before podcasts existed reads
  as Music, and every pre-existing test passes unchanged. (P-R-11)

## Traceability

| SC | Requirement | Test |
|---|---|---|
| P-SC-1 | P-R-1 | `NowPlayingCoreTests/PodcastTests.swift::podcastSnapshotFields`, `…::podcastPositionAdvances` |
| P-SC-2 | P-R-2 | `NowPlayingCoreTests/PodcastTests.swift::otherAppsAreNotFollowed` |
| P-SC-3 | P-R-3 | `NowPlayingCoreTests/PodcastTests.swift::podcastArtworkPolicy` |
| P-SC-4 | P-R-4 | `NowPlayingCoreTests/PodcastTests.swift::podcastUpcoming` |
| P-SC-5 | P-R-5 | `NowPlayingCoreTests/PodcastTests.swift::podcastPlayPause` |
| P-SC-6 | P-R-6 | `NowPlayingCoreTests/PodcastTests.swift::podcastSkips` |
| P-SC-7 | P-R-7 | `NowPlayingCoreTests/PodcastTests.swift::podcastHasNoLike` |
| P-SC-8 | P-R-8 | `NowPlayingCoreTests/PodcastTests.swift::appToBringForward` |
| — | P-R-9 | measured on the owner's Mac (task 3) |
| P-SC-10 | P-R-10 | `NowPlayingCoreTests/PodcastTests.swift::malformedLines`, `…::musicUnaffected` |
| P-SC-11 | P-R-11 | `NowPlayingCoreTests/PodcastTests.swift::oldSnapshotReadsAsMusic`, `…::playerRoundTrips`; all earlier tests unchanged |

## Decisions needed from the owner

1. **Rely further on the private route.** Podcast details, state and
   controls would all come from private MediaRemote, where today only
   "up next" does. A macOS or Xcode update that closes the route would
   take podcast support away entirely; Music would keep working.
   **Decided 2026-12-17: accepted by the owner (ADR-0003).**
2. **Polling.** Without a notification from Podcasts, the host app must
   ask MediaRemote every few seconds while Music is not playing. Each
   check starts the `swift` interpreter (about 0.2 s of work per check
   measured for the queue; startup cost not yet measured). The
   alternative is one long-running interpreter process that MediaRemote
   notifies of changes: lighter, but a background process to keep alive.
   **Decided 2026-12-19: one long-running process.** Polling would cost
   about a third of a core, and MediaRemote does notify a running
   process (see Open questions). See `plan.md`.

## Open questions

Each was answered by a throwaway script in `spikes/podcasts`, run on the
owner's Mac and deleted at close-out (in the repository history).

- [x] Does the *queue source* return the next episode? **Yes
      (2026-12-19).** With Podcasts set to continue automatically, a
      queue request for five items returned the current episode and the
      next four.
- [x] Which MediaRemote commands skip back and forward? **Answered
      2026-12-19:** command 4 ("next track") skips forward 30 s and
      command 5 ("previous track") skips back 15 s, the amounts of
      Podcasts' own buttons. Commands 12, 13, 17 and 18 were accepted
      but did nothing. (Play/pause is 2.)
- [x] How do we tell Podcasts is playing, and read its state? **Answered
      2026-12-19:** `MRMediaRemoteGetNowPlayingApplicationPID` gives the
      process (bundle `com.apple.podcasts`);
      `MRMediaRemoteGetNowPlayingApplicationIsPlaying` gives playing or
      paused; `MRMediaRemoteGetNowPlayingInfo` gives title, artist (the
      show), album (the date), artwork URL (`ArtworkIdentifier`),
      duration, elapsed time, playback rate and timestamp, with
      `ContentType = podcast`. Each answered in about 0.01 s.
- [x] Does MediaRemote notify a long-running process of changes? **Yes
      (2026-12-19).** After registering, the process received "is
      playing changed" on pause and play, and "info changed" (which
      carries a now-playing-item-changed key) within about 0.1 s. An
      episode change was not captured in the run, nor the idle CPU
      figure; both are checked when the watcher is built.
- [x] Cost of polling. **Measured 2026-12-19:** one check through the
      interpreter took 1.9 s and 1.6 s of CPU, almost all of it starting
      `swift`. Polling every 5 s would keep about a third of a core busy
      while Music is not playing, so polling is ruled out unless nothing
      else works.

## Verification

- [x] `swift test` passes (owner's Mac, 2026-12-19, after each task)
- [x] `scripts/check-traceability.sh` passes
- [x] The watcher reports pause, play and episode changes within about
      0.3 s; idle cost negligible CPU and about 230 MB of memory,
      accepted by the owner (plan, task 2)
- [x] Owner confirms on the Mac (2026-12-19, "looks fine"): episode,
      show, artwork and next episode shown; skip icons and titles, no
      like; skip back, skip forward and play/pause from the widget and
      the menu; changes shown within a few seconds (P-R-9, by eye, not
      timed); Podcasts brought forward on click; back to Music when
      Music plays
