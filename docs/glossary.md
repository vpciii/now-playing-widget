# Glossary

- **Current song** — the track Music is playing or has paused on.
- **Upcoming song** — the single track Music will play next, as reported
  by Music's real playback queue. Never an inference from playlist order.
- **Host app** — the background macOS app that reads Music's state and
  feeds the widget. It contains the widget extension.
- **Widget** — the WidgetKit extension that renders the latest snapshot.
  It reads no live data itself.
- **Snapshot** — the record the host app writes for the widget: player
  state, current song, upcoming song (or "unavailable"), and artwork.
- **Supported route** — Music's AppleScript interface plus its
  `com.apple.Music.playerInfo` distributed notification.
- **Queue source** — the private MediaRemote query that returns the
  playback queue (ADR-0001).
- **Details view** — the widget's expanded state, opened by clicking the
  song text: full title, artist and album of the current and upcoming
  songs.
- **Liked** — the song is a Favorite in Music (`favorited` in Music's
  scripting interface).
- **Rating** — whether the current song is liked or not.
- **Player** — the app the *snapshot* follows: Music, or Podcasts while
  macOS reports Podcasts as the app playing.
- **Episode** — a podcast episode. Shown in place of a song: its title,
  its show as the artist, its release date as the album.
- **Podcast watcher** — the long-running private MediaRemote script that
  reports Podcasts playback to the host app and carries out its
  controls (ADR-0003).
