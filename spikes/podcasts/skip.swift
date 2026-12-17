// Spike for specs/podcasts: send one MediaRemote command and report how the
// playback position moved. Not part of the app. Run while Podcasts plays:
//   COMMAND=13 /usr/bin/swift spikes/podcasts/skip.swift
import Foundation

guard let number = ProcessInfo.processInfo.environment["COMMAND"].flatMap(UInt32.init) else {
    print("set COMMAND to a command number, for example COMMAND=13"); exit(1)
}
guard let handle = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW),
      let sendPointer = dlsym(handle, "MRMediaRemoteSendCommand"),
      let infoPointer = dlsym(handle, "MRMediaRemoteGetNowPlayingInfo")
else { print("MediaRemote functions not found"); exit(1) }

typealias Send = @convention(c) (UInt32, CFDictionary?) -> Bool
typealias GetInfo = @convention(c) (DispatchQueue, @escaping @convention(block) (CFDictionary?) -> Void) -> Void
let send = unsafeBitCast(sendPointer, to: Send.self)
let getInfo = unsafeBitCast(infoPointer, to: GetInfo.self)

/// Title and position now, from the elapsed time MediaRemote reported at its timestamp.
func read(_ then: @escaping (String, Double?) -> Void) {
    getInfo(DispatchQueue.main) { info in
        let dict = (info as NSDictionary?) as? [String: Any] ?? [:]
        let title = dict["kMRMediaRemoteNowPlayingInfoTitle"] as? String ?? "?"
        guard let elapsed = dict["kMRMediaRemoteNowPlayingInfoElapsedTime"] as? Double else { return then(title, nil) }
        let rate = dict["kMRMediaRemoteNowPlayingInfoPlaybackRate"] as? Double ?? 0
        let at = dict["kMRMediaRemoteNowPlayingInfoTimestamp"] as? Date ?? Date()
        then(title, elapsed + Date().timeIntervalSince(at) * rate)
    }
}
func show(_ position: Double?) -> String { position.map { String(format: "%.1f s", $0) } ?? "unknown" }

read { title, before in
    print("before: \"\(title)\" at \(show(before))")
    print("sent command \(number): \(send(number, nil))")
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
        read { title, after in
            print("after 2 s: \"\(title)\" at \(show(after))")
            if let before, let after {
                print(String(format: "moved %.1f s (about +2 s if the command did nothing while playing)", after - before))
            }
            exit(0)
        }
    }
}
DispatchQueue.main.asyncAfter(deadline: .now() + 6) { print("timed out"); exit(2) }
RunLoop.main.run()
