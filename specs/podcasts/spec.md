# Spec: Podcasts in the widget and menu

- **Status:** Approved
- **Date:** 2026-12-17
- **Author:** Claude (draft), at the owner's request 2026-12-16;
  approved by the owner 2026-12-17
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

To be written with the plan, once the open questions below are answered:
one or more tests per requirement, cited as `P-SC-n`, except P-R-9,
which is measured.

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
   **Measured 2026-12-19: polling costs about a third of a core, so it
   is ruled out;** the long-running process is the plan if `watch.swift`
   shows MediaRemote notifies it.

## Open questions

Each is answered by a script in `spikes/podcasts` (see its README), run
on the owner's Mac.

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
- [ ] Does MediaRemote notify a long-running process of changes?
      (`watch.swift`, not yet run.)
- [x] Cost of polling. **Measured 2026-12-19:** one check through the
      interpreter took 1.9 s and 1.6 s of CPU, almost all of it starting
      `swift`. Polling every 5 s would keep about a third of a core busy
      while Music is not playing, so polling is ruled out unless nothing
      else works.
