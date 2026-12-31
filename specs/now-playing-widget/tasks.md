# Tasks: Now Playing desktop widget

- **Status:** Done
- **Spec:** ./spec.md
- **Plan:** ./plan.md

Each task is one small change to `main` (a PR once the repository has a
remote). Mark tasks as you go: `[ ]` → `[~]` (in progress) → `[x]` (done).

---

## Task 1 — Scaffold the project and the snapshot model `[x]`

- **Depends on:** —
- **PR:** —

**What:** Core package with the *snapshot* model and builder, the app and
widget targets generated from `project.yml`, and a widget that renders a
*snapshot* from the shared container.

**Acceptance criteria:**
- [x] `swift test` passes in `Packages/NowPlayingCore` (11 tests)
- [x] Tests cite SC-1, SC-2, SC-4, SC-5, SC-6, SC-7, SC-8
- [x] App and widget build from the generated project
- [x] Signing situation verified and recorded (plan risk 1): ad hoc works; see plan Decisions
- [x] Widget appears in the widget gallery in the large size only (owner added it, 2026-11-19)
- [x] Relay notification from the sandboxed widget reaches the host app (logged `relayed command: back / next / playpause`, 2026-11-19)
- [x] `docs/architecture.md` written
- [x] Traceability table updated

---

## Task 2 — Show the current song from the supported route `[x]`

- **Depends on:** Task 1
- **PR:** —

**What:** The host app observes Music, reads the *current song* and
artwork, writes the *snapshot* and reloads the widget.

**Acceptance criteria:**
- [x] Widget shows title, artist, album and artwork of the *current song* (owner confirmed on the desktop, 2026-11-19)
- [x] "Not playing" and paused states shown (SC-7, SC-8 end to end): paused published and reloaded; "not playing" published when Music stopped (2026-11-19); both confirmed by the owner on the desktop (2026-12-31)
- [x] Stale protection entry at `expectedEndAt` (`staleProtection` test)
- [x] Refresh latency measured and reported to the owner (spec open
      question). 2026-11-19, 12 changes on the full build (queue lookup
      and artwork included): Music's notification to reload request
      0.35 to 0.6 s; reload request to the widget's timeline request
      about 12 ms. A button press reaches the widget in roughly 0.6 to
      0.8 s. Not measured: behaviour over a long listening day, where
      WidgetKit may start throttling reloads.
- [x] Tests cite SC-3

---

## Task 3 — Add the upcoming song from the queue source `[x]`

- **Depends on:** Task 2
- **PR:** —

**What:** Bundle and run the *queue source* script, parse it, fetch the
upcoming artwork, fall back to "unavailable".

**Acceptance criteria:**
- [x] Widget shows the *upcoming song* for a streamed playlist (host app published "Rippling Reveries" with artwork after "Fields of Dusk"; on-desktop look to be confirmed by the owner)
- [x] Tests cite SC-4, SC-10 (and SC-5 for each script failure mode)
- [x] Manual matrix recorded: shuffle, local playlist, radio/Autoplay
      (spec open question). Shuffle and radio confirmed 2026-11-19;
      local playlist not applicable (the owner has no local library);
      Autoplay after a playlist ends not separately checked.

---

## Task 4 — Overlay layout and controls `[x]`

> 2026-11-19: pulled ahead of task 3 at the owner's request (artwork
> should fill the widget and stay visible when the desktop mutes it).

- **Depends on:** Task 3
- **PR:** —

**What:** Full-artwork layout with overlaid text and scrim; skip, back
and play/pause controls through the relay.

**Acceptance criteria:**
- [x] Tests cite SC-11, SC-12, SC-13, SC-14, SC-15, SC-16, SC-17
- [x] Each control checked against real Music (owner: back, play/pause and skip all work, 2026-11-19; each press logged once and followed by Music's notification)
- [x] Clicking outside the controls and song text brings Music forward (R-13; owner clicked the artwork, 2026-12-31)

---

## Task 5 — Login item, menu bar item, and close-out `[x]`

- **Depends on:** Task 4
- **PR:** —

**What:** Start at login, Quit from the menu bar, logging, README.

**Acceptance criteria:**
- [x] Tests cite SC-9 (installed copy logged `login item: registeredNow=true enabled=true`; after a reboot on 2026-11-19 the app was running from `/Applications` without being launched, and the owner saw the widget update when Music started)
- [x] `scripts/check-traceability.sh` passes with every SC covered
- [x] README with build, install and undo steps
- [x] Spec open questions resolved; spec marked `Implemented` (2026-11-19)

---

## Task 6 — Details view on click `[x]`

- **Depends on:** Task 4
- **PR:** —

**What:** Clicking the song text opens the *details view* with both songs
in full; clicking again or a track change closes it (R-21, added
2026-11-19).

**Acceptance criteria:**
- [x] Tests cite SC-18
- [x] Installed build runs with no widget errors logged
- [x] Owner confirms on the desktop: opens on click, closes on click and
      on track change, long titles are not cut off (owner: "the details do work", 2026-11-19)

---

## Task 7 — Like control `[x]`

- **Depends on:** Task 4
- **PR:** —

**What:** A like button for the *current song*, showing the *rating*
Music reports (R-22, R-25, added 2026-11-19). The dislike button built
with it was withdrawn the same day (R-23, R-24).

**Acceptance criteria:**
- [x] Tests cite SC-19, SC-22 (SC-20 and SC-21 withdrawn)
- [x] Installed build reads the rating (`rating=none` logged) with no
      widget errors
- [x] Like and remove like against real Music (2026-11-19: a simulated
      press published `rating=liked` 4 s later; remove like published
      `rating=none` within 1 s; the song was restored afterwards)
- [x] Dislike: did not work for streamed songs over AppleScript, and
      Music reports its own dislike command as disabled. Removed at the
      owner's decision, 2026-11-19.
- [x] Owner confirms the like button on the desktop: the icon fills after
      a like and empties when it is removed (2026-12-31)

---

## Not observed by the owner at close-out

At close-out (2026-11-19) these were covered by a test or a logged run,
but nobody had watched them on the desktop. The owner confirmed the first
four on 2026-12-31:

- [x] The "Not playing" state (task 2).
- [x] Clicking the artwork to bring Music forward, R-13, a SHOULD (task 4).
- [x] The like button on the desktop (task 7).
- [x] No "Not playing" flicker when switching playlists.

Still not observed:

- Autoplay after a playlist ends, and WidgetKit throttling over a long
  listening day.
