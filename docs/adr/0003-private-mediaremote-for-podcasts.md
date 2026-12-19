# ADR 0003: Private MediaRemote for Podcasts playback

- **Status:** Accepted
- **Date:** 2026-12-17
- **Deciders:** repo owner
- **Extends:** ADR-0001

## Context

The owner wants the widget and menu to follow Apple's Podcasts app
(spec `podcasts`). Podcasts is assumed to offer no scripting interface
like Music's AppleScript dictionary, so the *supported route* cannot
read or control it.

On the owner's Mac on 2026-12-17 (macOS 27.2):

- The *queue source* (ADR-0001), run while Podcasts played, returned the
  episode's title, show, release date and artwork URL.
- `MRMediaRemoteSendCommand` with command 2 (toggle play/pause), run
  through the same Apple-signed `swift` interpreter, paused the episode.

## Decision

For Podcasts playback only, the host app reads the episode, its state
and its queue, and sends play/pause and skip commands, through private
MediaRemote run by Xcode's `swift` interpreter, as ADR-0001 does for
Music's upcoming song. Music keeps using the supported route for
everything but the queue.

Approved by the owner on 2026-12-17, with the trade-off below stated.

How the host app learns of changes (polling, or one long-running
interpreter process that MediaRemote notifies) is decided separately,
after measuring both (spec `podcasts`, Decisions needed 2).

## Alternatives considered

- **Leave podcasts out** — the original spec's non-goal. Safe, but the
  owner wants them.
- **Media keys (simulated key presses) for controls** — need
  Accessibility permission, reach whichever app macOS picks, and give no
  way to read the episode, so the private route is needed anyway.
- **Read the Podcasts window through Accessibility** — needs the window
  open and breaks on UI changes.

## Consequences

- Podcast support depends entirely on the private route. If a macOS or
  Xcode update closes it, podcasts show as "not playing" with no
  controls; Music keeps working, except its upcoming song (as today).
- The undocumented MediaRemote functions and command numbers used here
  can change without notice.
- More `swift` interpreter runs, at least one per podcast change; their
  cost is measured before the change-detection design is chosen.

## References

- `specs/podcasts/spec.md`
- ADR-0001
