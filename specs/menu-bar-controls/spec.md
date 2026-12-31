# Spec: Controls in the menu bar item

- **Status:** Implemented
- **Date:** 2026-12-16
- **Author:** Claude (draft), at the owner's request 2026-12-16;
  implemented 2026-12-16, last checks confirmed by the owner 2026-12-31
- **Related specs:** [Now Playing desktop widget](../now-playing-widget/spec.md) (frozen)

> Editable while `Draft` / `Under review` / `Approved`; freezes once the
> PR that marks it `Implemented` merges. Ids carry the `MB-` prefix so
> they do not collide with the widget spec's.

## Problem

Desktop widgets are only visible when the desktop is. With windows open,
the owner cannot reach the widget's controls without moving them aside.
The host app already has a menu bar item, which is always reachable, but
it only offers Quit.

## Goals

1. The owner can go back, play/pause, skip and like from the menu bar
   item, without the widget being visible and without bringing Music
   forward.
2. The menu shows enough to know what those controls will act on.

## Non-goals

- Controls the widget does not have (see the widget spec's non-goals).
- Global keyboard shortcuts.
- Showing the upcoming song in the menu.

## Requirements

Terms in *italics* are defined in `docs/glossary.md`.

- **MB-R-1 (MUST)** While Music is playing or paused, the menu bar
  item's menu offers back, play/pause, next and like, in the widget's
  order.
- **MB-R-2 (MUST)** Each menu command issues exactly the command the
  widget's matching control issues, over the *supported route*, whether
  or not the *queue source* works.
- **MB-R-3 (MUST)** Each command's title says what choosing it will do:
  "Pause" while playing and "Play" while paused; "Like" when the
  *current song* is not *liked* and "Remove Like" when it is. Each
  shows the widget's icon for that control beside its title.
- **MB-R-4 (MUST NOT)** The menu offers no controls in the "not playing"
  state; it says "Not playing".
- **MB-R-5 (MUST)** The menu names the *current song*, its artist and
  album, and marks it when paused.
- **MB-R-6 (MUST)** Quit stays in the menu, as its last item (widget
  spec R-9).
- **MB-R-7 (SHOULD)** Choosing the song's title brings Music to the
  front, as clicking the widget's artwork does (widget spec R-13).
  Added 2026-12-16 at the owner's request.
- **MB-R-8 (SHOULD)** The song's title line shows the *current song*'s
  artwork as its icon when there is one, and a music note when there is
  not. (Added 2026-12-16 at the owner's request. A first attempt drew no
  icon because macOS menus hide a label's icon by default; the control
  icons had the same problem.)

## Success criteria

- **MB-SC-1** — Given a playing or paused *snapshot*, the menu's
  commands are back, play/pause, next, like. (MB-R-1)
- **MB-SC-2** — The menu's commands equal the widget layout's controls
  for the same *snapshot*, each issues exactly one command, and they are
  offered when the *queue source* has failed. (MB-R-2)
- **MB-SC-3** — Play/pause is titled "Pause" when playing and "Play"
  when paused; like is "Like" or "Remove Like" by the *rating*; each
  command's icon is the widget control's. (MB-R-3)
- **MB-SC-4** — A "not playing" *snapshot*, or none yet, gives a menu
  with no commands whose first line is "Not playing". (MB-R-4)
- **MB-SC-5** — A playing menu starts with the title and then
  "artist — album"; a paused one starts with "Paused: " and the title.
  (MB-R-5)
- **MB-SC-6** — Quit is the last item in every state. (MB-R-6)
- **MB-SC-7** — The title line is an item that can be chosen, not
  plain text. Bringing Music forward is checked by hand. (MB-R-7)
- **MB-SC-8** — The song line carries the *snapshot*'s artwork file
  when it has one, and none when it does not. Drawing it is checked by
  hand. (MB-R-8)

## Traceability

| SC | Requirement | Test |
|---|---|---|
| MB-SC-1 | MB-R-1 | `NowPlayingCoreTests/MenuBarMenuTests.swift::menuOffersControls` |
| MB-SC-2 | MB-R-2 | `NowPlayingCoreTests/MenuBarMenuTests.swift::menuCommandsMatchWidget`, `…::menuIndependentOfQueueSource` |
| MB-SC-3 | MB-R-3 | `NowPlayingCoreTests/MenuBarMenuTests.swift::menuTitlesSayWhatHappens`, `…::menuCommandsMatchWidget` |
| MB-SC-4 | MB-R-4 | `NowPlayingCoreTests/MenuBarMenuTests.swift::notPlayingMenuHasNoControls` |
| MB-SC-5 | MB-R-5 | `NowPlayingCoreTests/MenuBarMenuTests.swift::menuNamesTheSong` |
| MB-SC-6 | MB-R-6 | `NowPlayingCoreTests/MenuBarMenuTests.swift::quitIsLast` |
| MB-SC-7 | MB-R-7 | `NowPlayingCoreTests/MenuBarMenuTests.swift::menuNamesTheSong` |
| MB-SC-8 | MB-R-8 | `NowPlayingCoreTests/MenuBarMenuTests.swift::songLineCarriesArtwork` |

## Design

`MenuBarMenu` in the core package builds the menu's items from a
*snapshot*, taking its commands and icons from `WidgetLayout` so the two
cannot drift apart. The coordinator publishes each *snapshot* it writes;
the menu observes it and calls the coordinator's `perform`, the same
path a relayed widget press takes, including the fresh readings after a
like.

## Verification

- [x] `swift test` passes in `Packages/NowPlayingCore` (owner's Mac,
      2026-12-16; the install that followed only runs after it passes)
- [x] `scripts/check-traceability.sh` passes
- [x] Release build installs (2026-12-16; Xcode printed warnings about
      its out-of-date device and simulator components, unrelated)
- [x] Owner confirms the control icons and the artwork appear in the
      menu (2026-12-16)
- [x] Owner confirms the controls work from the menu (2026-12-16)
- [x] Like works from the menu for a song played from an album or
      playlist (owner, 2026-12-16). For a song played from a station it
      does nothing, and neither does Music's own Favorite star: Music
      keeps no Favorite for station playback. Not a fault of this
      feature; noted in the README's limitations.
      Disabling Like during station playback was considered and not
      done: Music's `current playlist` cannot be read for a station, but
      equally cannot for an Apple Music album outside the library, where
      Like works (checked by the owner, 2026-12-16). Music offers no
      other way to tell the two apart.
- [x] Owner confirms the play/pause and like titles flip after use,
      choosing the title brings Music forward, and the artwork changes
      with the song (2026-12-31)
