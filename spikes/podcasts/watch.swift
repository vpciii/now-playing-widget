// Spike for specs/podcasts: does MediaRemote tell a long-running process
// about changes, and what does waiting cost? Not part of the app. Run, then
// pause, play and change episode in Podcasts within 60 seconds:
//   /usr/bin/swift spikes/podcasts/watch.swift
import Foundation

let start = Date()
func stamp() -> String { String(format: "[%5.1fs]", Date().timeIntervalSince(start)) }

guard let handle = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW),
      let registerPointer = dlsym(handle, "MRMediaRemoteRegisterForNowPlayingNotifications")
else { print("MediaRemote functions not found"); exit(1) }
typealias Register = @convention(c) (DispatchQueue) -> Void
unsafeBitCast(registerPointer, to: Register.self)(DispatchQueue.main)

let symbols = [
    "kMRMediaRemoteNowPlayingInfoDidChangeNotification",
    "kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification",
    "kMRMediaRemoteNowPlayingApplicationDidChangeNotification",
    "kMRMediaRemoteNowPlayingPlaybackQueueChangedNotification",
]
var observers: [NSObjectProtocol] = []
for symbol in symbols {
    // The exported constant holds the notification's real name.
    let name = dlsym(handle, symbol).map { $0.load(as: CFString.self) as String } ?? symbol
    observers.append(NotificationCenter.default.addObserver(forName: Notification.Name(name), object: nil, queue: .main) { note in
        let short = symbol.replacingOccurrences(of: "kMRMediaRemoteNowPlaying", with: "")
        let keys = (note.userInfo ?? [:]).keys.map { "\($0)" }.sorted().joined(separator: ", ")
        print("\(stamp()) \(short)\(keys.isEmpty ? "" : "  [\(keys)]")")
    })
}
print("\(stamp()) listening for 60 s: pause, play and change episode in Podcasts now")

DispatchQueue.main.asyncAfter(deadline: .now() + 60) {
    var usage = rusage()
    getrusage(RUSAGE_SELF, &usage)
    let cpu = Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec)
        + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec) / 1_000_000
    print("\(stamp()) done; CPU time used by this process: \(String(format: "%.2f", cpu)) s")
    exit(0)
}
RunLoop.main.run()
