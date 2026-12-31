# Spec: Recover a hung podcast watcher

- **Status:** Implemented
- **Date:** 2026-12-27
- **Author:** Claude (draft), at the owner's request 2026-12-27;
  implemented 2026-12-31
- **Related specs:** [Podcasts in the widget and menu](../podcasts/spec.md)
  (frozen; its plan's Risks, item 2, records this gap)
- **Related ADRs:** ADR-0001, ADR-0003

> Editable while `Draft` / `Under review` / `Approved`; freezes once the
> PR that marks it `Implemented` merges. Ids carry the `PW-` prefix.
> Merging the PR that adds this spec approves it.

## Problem

The host app restarts the *podcast watcher* only when it exits. Two
faults follow, both found by reading the code:

- **A hang is never noticed.** The watcher prints a line only after four
  MediaRemote questions have all been answered. If one never is, or the
  process is stuck, no line comes, and the widget keeps showing the last
  episode and state until the app is restarted.
- **The restart backoff does not back off.** The podcasts plan restarts
  the watcher after 5 s, 30 s, then every 5 minutes. Every line resets
  that count, and the watcher prints a line as it starts, so one that
  starts, prints and dies is restarted every 5 s for good, at about 1.6 s
  of CPU each time.

## Goals

1. A hung watcher is noticed and replaced without the owner doing
   anything.
2. A watcher that keeps failing costs next to nothing.
3. Music behaves exactly as before.

## Non-goals

- Finding out why MediaRemote stops answering.
- Polling by starting the interpreter: measured as too costly (podcasts
  spec, Open questions).
- Changing what the widget shows for podcasts.

## Requirements

Terms in *italics* are defined in `docs/glossary.md`.

- **PW-R-1 (MUST)** A *podcast watcher* that stops answering, or never
  prints its first line, is noticed within 60 seconds of the Mac being
  awake, killed, and restarted.
- **PW-R-2 (MUST)** From then until the new watcher reports, podcasts
  show as "not playing" and the *snapshot* follows Music (as podcasts
  spec P-R-10).
- **PW-R-3 (MUST NOT)** A working watcher is not restarted because
  nothing has changed for a long time, or because the Mac slept.
- **PW-R-4 (MUST)** Restarts in a row wait 5 s, 30 s, then 5 minutes
  each time, whether the watcher exited, hung or could not be started,
  and whether or not it printed lines first.
- **PW-R-5 (MUST)** Once a run has lasted 5 minutes and is still printing
  lines, earlier failures are forgotten.
- **PW-R-6 (MUST)** When only the queue goes unanswered, the episode still
  shows, with "up next unavailable" (as podcasts spec P-R-4).
- **PW-R-7 (MUST)** Music playback behaves exactly as before: every
  existing test still passes unchanged.

## Success criteria

- **PW-SC-1** — A watcher that prints no line between two checks, or none
  after starting, is reported as hung, also when the one before it had
  printed lines. (PW-R-1)
- **PW-SC-2** — A watcher that answers every probe is never reported as
  hung, and the probe is not a number any control sends. (PW-R-3)
- **PW-SC-3** — A watcher that starts, prints one line and fails, over and
  over, waits 5 s, 30 s, then 5 minutes every time. (PW-R-4)
- **PW-SC-4** — After a line at least 5 minutes into a run the next wait
  is 5 s again; after a shorter run it is not. (PW-R-5)
- **PW-R-2** and **PW-R-6** are in the process handling and the script,
  and are checked on the owner's Mac, not tested.

## Traceability

| SC | Requirement | Test |
|---|---|---|
| PW-SC-1 | PW-R-1 | `NowPlayingCoreTests/PodcastWatcherHealthTests.swift::silentWatcherHasHung`, `…::watcherThatNeverStartsHasHung`, `…::restartedWatcherStartsAfresh` |
| PW-SC-2 | PW-R-3 | `NowPlayingCoreTests/PodcastWatcherHealthTests.swift::answeringWatcherIsLeftAlone`, `…::probeIsNotACommand` |
| PW-SC-3 | PW-R-4 | `NowPlayingCoreTests/PodcastWatcherHealthTests.swift::backsOffDespiteFirstLine` |
| PW-SC-4 | PW-R-5 | `NowPlayingCoreTests/PodcastWatcherHealthTests.swift::steadyRunForgetsFailures` |
| — | PW-R-2, PW-R-6 | checked on the owner's Mac |
| — | PW-R-7 | all earlier tests unchanged |

## Design

Every 30 s the host app checks the watcher. If a line has come since the
last check, it writes `0` to the watcher's input, and the watcher reads
everything again and prints a line. If none has come, the watcher has
hung: it is killed and restarted. The running process answers, so no
interpreter is started. A freeze shows for 30 to 60 s before it is
noticed.

- The answer takes the same path as a real change, so it also proves
  MediaRemote is answering, which a bare "I am alive" would not. It
  repeats the last line, so it is dropped before it reaches the widget;
  if a change was missed, it corrects it.
- `PodcastWatcherHealth` in the core package decides; `PodcastWatcher`
  runs the timer and the process. Both use clocks that stop while the
  Mac sleeps.
- The kill is SIGKILL, because a stuck process may never act on SIGTERM.
  Output from a process already given up on is ignored.
- In the script, a queue that gives no answer in 5 s counts as failed.
  Overlapping reports no longer release each other's queue request,
  which could itself have left one unanswered, and a slow report never
  prints over a newer one.

## Risks

- **MediaRemote might stay silent in some state not tried.** A working
  watcher would then be restarted about every 5 minutes. It does answer
  with nothing playing (checked below).

## Verification

- [x] `scripts/check-traceability.sh` passes
- [x] All 74 core tests pass on Linux (Swift 6.2.1, 2026-12-27), with a
      stand-in for WidgetKit, which Linux does not have
- [x] `PodcastWatcher`, on Linux with a stand-in helper and shortened
      waits: a frozen helper is killed and replaced, one that prints and
      dies backs off, one that answers is left alone (2026-12-27)
- [x] `swift test` passes and the app and widget build on macOS (GitHub
      Actions, macOS 27.0.1, Xcode 27.2, 2026-12-31)
- [x] With nothing playing for 2 minutes, "watcher line" appears in the
      log about every 30 s and "watcher hung" does not (owner's Mac,
      2026-12-31). The queue answers with an error then, "Could not find
      the specified now playing client", which counts as an answer.
- [x] With the watcher frozen (`pkill -STOP -f podcast-watcher.swift`)
      while an episode plays, "watcher hung" is logged, the widget leaves
      the episode, and it comes back after the restart, 5 s later; the
      podcast itself plays on (owner's Mac, 2026-12-31)
- [x] With the watcher killed twice in a row
      (`pkill -KILL -f podcast-watcher.swift`), the second wait is longer
      than the first (confirmed by the owner, 2026-12-31; the log kept
      shows the restart and the episode returning, not the two waits)
- [x] The watcher's idle CPU is still negligible (owner, 2026-12-31)
- [x] Music plays, skips and shows up next as before (owner, 2026-12-31)
