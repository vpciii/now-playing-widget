# Podcasts spike

Throwaway scripts that answer the open questions in
[`specs/podcasts/spec.md`](../../specs/podcasts/spec.md). They are not
part of the app and are deleted once the answers are recorded in the
spec. Each runs through Xcode's `swift` interpreter, the only caller
private MediaRemote answers (ADR-0001).

Before starting: quit Music or make sure it is not playing, open
Podcasts, put at least one episode in **Up Next**, and play an episode.

1. **What MediaRemote reports, and how long a check takes**

   ```sh
   time /usr/bin/swift spikes/podcasts/probe.swift
   ```

2. **Which commands skip back and forward.** Run each line on its own
   and note what Podcasts does. Each moves the playback position or the
   episode.

   ```sh
   COMMAND=12 /usr/bin/swift spikes/podcasts/skip.swift
   COMMAND=13 /usr/bin/swift spikes/podcasts/skip.swift
   COMMAND=17 /usr/bin/swift spikes/podcasts/skip.swift
   COMMAND=18 /usr/bin/swift spikes/podcasts/skip.swift
   COMMAND=4 /usr/bin/swift spikes/podcasts/skip.swift
   ```

3. **Whether a running process is told about changes.** Start it, then
   within 60 seconds pause, play, and start a different episode.

   ```sh
   /usr/bin/swift spikes/podcasts/watch.swift
   ```

Paste all the output back.
