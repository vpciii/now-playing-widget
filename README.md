# Now Playing widget

A large macOS desktop widget for the Music and Podcasts apps. The
artwork fills the widget, with the current song or episode, what comes
up next, and playback controls laid over it.

- **Current and upcoming song**, with artwork for both. The upcoming song
  comes from Music's real queue, so it is right under shuffle and on
  radio stations.
- **Controls:** back, play/pause, skip, and a like button that sets the
  song as a Favorite in Music.
- **Podcasts:** while an episode plays in Podcasts, the widget and menu
  show the episode, the show and its artwork, with the next episode, and
  back and skip jump 15 seconds back and 30 forward.
- **Menu bar controls:** the same controls, the current song and its
  artwork in the app's menu bar menu, for when windows cover the widget.
- **Details view:** click the song text to see the full title, artist and
  album of both songs; click again to close it.
- **Behaves like a stock widget:** add it from the widget gallery, place
  it on the desktop or in Notification Center. It updates within about a
  second of a track change.

A personal project, shared as is. It reads the upcoming song, and
everything about podcasts, through a private macOS API by a route that
works around a restriction Apple added, so it may break with any macOS
or Xcode update and cannot be distributed through the App Store; see
[ADR 0001](docs/adr/0001-private-mediaremote-for-upcoming-song.md) and
[ADR 0003](docs/adr/0003-private-mediaremote-for-podcasts.md). There
are no releases: you build it yourself.

Not affiliated with or endorsed by Apple. Apple Music is a trademark of
Apple Inc.

## Requirements

- macOS 15 or later. Built and tested on macOS 27.2 only.
- Xcode, for the build tools and for the `swift` interpreter the app uses
  at runtime to read the upcoming song. Open Xcode once after installing
  it so it finishes setting up.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen), to generate the
  Xcode project: `brew install xcodegen`.

No Apple developer account is needed. The app is signed to run locally.

## Install

```sh
git clone https://github.com/vpciii/now-playing-widget.git
cd now-playing-widget
scripts/install.sh
```

The script builds a release copy, installs it to
`/Applications/NowPlaying.app`, starts it, and registers it to start at
login. Then:

1. **Allow the Music permission.** The first time a song plays, macOS
   asks whether "NowPlaying" may control Music. Choose Allow. Without it
   the widget stays on "Not playing".
2. **Add the widget.** Right-click the desktop, choose Edit Widgets,
   search for "Now Playing", and add it. It comes in the large size only.
3. **Play something in Music.**

The app has no window and no Dock icon. It lives in the menu bar as a
pair of beamed notes, with a menu described under "Using it".

## Using it

### On the widget

| Click | What happens |
|---|---|
| Back, play/pause, skip | The same as Music's own buttons. Back restarts the song, or goes to the previous one if the song has only just started. |
| Thumbs up | Likes the song (a Favorite in Music), or removes the like. The icon fills a few seconds after a like, because Music is slow to report it. |
| Song title, artist or "up next" | Opens or closes the details view. |
| Artwork | Brings Music to the front. |

### From the menu bar

Click the notes in the menu bar. The menu shows the current song with
its artwork, then its artist and album, then the same controls as the
widget, then Quit. Use it when windows cover the widget.

| Menu item | What happens |
|---|---|
| Song title | Brings Music to the front. Shows "Paused:" before the title while paused. |
| Back, Play/Pause, Next | The same as the widget's buttons. Play/Pause is named for what it will do. |
| Like / Remove Like | The same as the widget's thumbs up. Changes to Remove Like a few seconds after a like. |
| Quit Now Playing | Quits the app; the widget then shows "Not playing". |

When nothing is playing, the menu shows only "Not playing" and Quit.

### Podcasts

Play an episode in Apple's Podcasts app and the widget and menu follow
it; play something in Music and they go back to Music. Whichever app
macOS last reports as playing wins.

- The title is the episode, the artist line is the show, and the album
  line is the release date.
- Back skips 15 seconds back and skip jumps 30 seconds forward, with
  icons that say so. In the menu they are "Skip Back 15 Seconds" and
  "Skip Forward 30 Seconds".
- There is no like button for episodes.
- Clicking the artwork or the menu's title brings Podcasts forward.
- Starting one app does not pause the other: on a Mac, Music and
  Podcasts can play at the same time. The widget then follows the one
  you started last, and its controls act on that one, so pause the other
  in its own app.

### Muted widgets

When the desktop is covered by a window, macOS mutes all desktop widgets.
The widget darkens its artwork in that state so the text stays readable.
To keep widgets in full colour, see System Settings > Desktop & Dock.

## Troubleshooting

- **The widget is not in the gallery.** Make sure the app has been
  started once (`open /Applications/NowPlaying.app`), then reopen Edit
  Widgets.
- **It says "Not playing" while music plays.** Check that NowPlaying is
  allowed under System Settings > Privacy & Security > Automation, and
  that the app is running (look for the menu bar icon, or run
  `pgrep -x NowPlaying`).
- **It says "Up next unavailable".** The private route to Music's queue
  is not answering. Check that Xcode is installed and `/usr/bin/swift`
  runs. If it stopped after a macOS or Xcode update, Apple may have
  closed the route; everything else keeps working.
- **Podcasts show as "Not playing".** Podcast support runs a helper
  through Xcode's `swift` interpreter, like "up next". Check that Xcode
  is installed, and look for "watcher" lines in the app's log (below).
  If it stopped after a macOS or Xcode update, Apple may have closed the
  route; Music keeps working.
- **A podcast stays on screen after it stopped, or drops to "Not
  playing" for a moment.** The helper has frozen. The app notices within
  a minute and restarts it by itself; after repeated failures it waits up
  to 5 minutes between tries.
- **No menu bar icon.** Menu bar managers such as Bartender hide new
  items by default. Look in the manager's hidden section.
- **macOS asks for the Music permission again.** The permission is tied
  to the build, so it is asked again after each reinstall.
- **The widget shows old code after a rebuild.** macOS keeps the previous
  widget process alive. Use `scripts/run.sh` or `scripts/install.sh`,
  which stop it.

To see what the app is doing:

```sh
log stream --info --predicate 'subsystem BEGINSWITH "local.nowplaying"'
```

## Limitations

- Works with Apple's Music and Podcasts apps only.
- Podcast support keeps a helper process running for as long as the app
  runs. It uses almost no CPU but about 230 MB of memory, nearly all of
  it Xcode's `swift` interpreter (shown as `swift-frontend` in Activity
  Monitor).
- One size (large) and one upcoming song.
- The like button does nothing for a song played from a station: Music
  keeps no Favorite for station playback, even from its own star. Play
  the song from its album or a playlist to like it.
- No dislike button: Music discards a dislike set from outside the app
  for streamed songs.
- The only network use is downloading artwork from Apple's image servers.
  Nothing is sent anywhere.

## Uninstall

```sh
scripts/uninstall.sh
```

Removes the app, its login item and
`~/Library/Application Support/NowPlaying`. To revoke the Music
permission as well, use System Settings > Privacy & Security >
Automation.

## Develop

```sh
scripts/run.sh                                  # build and run a debug copy
(cd Packages/NowPlayingCore && swift test)      # unit tests
scripts/check-traceability.sh                   # every spec criterion has a test
```

Run `scripts/install.sh` again afterwards to go back to the installed
copy; only one copy of the app should exist at a time.

GitHub Actions runs the unit tests, the criterion check and a release
build on every pull request and every push to `main`. It does not test
Music, Podcasts or the private macOS API; check those on a Mac.

The logic lives in a small Swift package (`Packages/NowPlayingCore`) that
is tested without Music or WidgetKit. The app and the widget are thin
layers over it.

## Documentation

- [Spec](specs/now-playing-widget/spec.md), [plan](specs/now-playing-widget/plan.md)
  and [tasks](specs/now-playing-widget/tasks.md)
- [Menu bar controls spec](specs/menu-bar-controls/spec.md)
- [Podcasts spec](specs/podcasts/spec.md) and [plan](specs/podcasts/plan.md)
- [Podcast watcher recovery spec](specs/podcast-watcher-recovery/spec.md)
- [Architecture](docs/architecture.md)
- [Glossary](docs/glossary.md)
- [Decisions](docs/adr/)

## License

[MIT](LICENSE).
