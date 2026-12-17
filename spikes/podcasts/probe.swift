// Spike for specs/podcasts: what private MediaRemote reports about the app
// that is now playing. Not part of the app. Run while Podcasts plays:
//   time /usr/bin/swift spikes/podcasts/probe.swift
import AppKit
import ObjectiveC

let start = Date()
func stamp() -> String { String(format: "[%.2fs]", Date().timeIntervalSince(start)) }

guard let handle = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW) else {
    print("MediaRemote not found"); exit(1)
}
func load<T>(_ name: String, as type: T.Type) -> T? {
    guard let pointer = dlsym(handle, name) else { print("missing function: \(name)"); return nil }
    return unsafeBitCast(pointer, to: type)
}

typealias GetPID = @convention(c) (DispatchQueue, @escaping @convention(block) (Int32) -> Void) -> Void
typealias GetIsPlaying = @convention(c) (DispatchQueue, @escaping @convention(block) (Bool) -> Void) -> Void
typealias GetInfo = @convention(c) (DispatchQueue, @escaping @convention(block) (CFDictionary?) -> Void) -> Void

var pending = 4
func done() {
    pending -= 1
    if pending == 0 { print("\(stamp()) done"); exit(0) }
}

// 1. Which app is now playing.
if let getPID = load("MRMediaRemoteGetNowPlayingApplicationPID", as: GetPID.self) {
    getPID(DispatchQueue.main) { pid in
        let app = NSRunningApplication(processIdentifier: pid)
        print("\(stamp()) now playing app: pid \(pid), bundle \(app?.bundleIdentifier ?? "unknown")")
        done()
    }
} else { done() }

// 2. Playing or paused.
if let isPlaying = load("MRMediaRemoteGetNowPlayingApplicationIsPlaying", as: GetIsPlaying.self) {
    isPlaying(DispatchQueue.main) { playing in
        print("\(stamp()) is playing: \(playing)")
        done()
    }
} else { done() }

// 3. Everything in the now-playing info, artwork summarised.
func describe(_ value: Any) -> String {
    if let data = value as? Data { return "<\(data.count) bytes>" }
    let text = "\(value)".replacingOccurrences(of: "\n", with: " ")
    return text.count > 100 ? String(text.prefix(100)) + "…" : text
}
if let getInfo = load("MRMediaRemoteGetNowPlayingInfo", as: GetInfo.self) {
    getInfo(DispatchQueue.main) { info in
        let dict = (info as NSDictionary?) as? [String: Any] ?? [:]
        print("\(stamp()) now playing info (\(dict.count) keys):")
        for key in dict.keys.sorted() {
            print("  \(key.replacingOccurrences(of: "kMRMediaRemoteNowPlayingInfo", with: "")) = \(describe(dict[key]!))")
        }
        done()
    }
} else { done() }

// 4. The playback queue, as the app's queue source asks for it but longer.
func queue() {
    guard let requestClass = NSClassFromString("MRPlaybackQueueRequest"),
          let originClass = NSClassFromString("MROrigin"),
          let configurationClass = NSClassFromString("MRNowPlayingControllerConfiguration") as? NSObject.Type,
          let controllerClass = NSClassFromString("MRNowPlayingController") as? NSObject.Type,
          let method = class_getClassMethod(requestClass, NSSelectorFromString("defaultPlaybackQueueRequestWithRange:"))
    else { print("queue: MediaRemote classes changed"); done(); return }
    typealias MakeRequest = @convention(c) (AnyClass, Selector, NSRange) -> AnyObject?
    let makeRequest = unsafeBitCast(method_getImplementation(method), to: MakeRequest.self)
    guard let request = makeRequest(requestClass, NSSelectorFromString("defaultPlaybackQueueRequestWithRange:"),
                                    NSRange(location: 0, length: 5)),
          let origin = (originClass as AnyObject).perform(NSSelectorFromString("localOrigin"))?.takeUnretainedValue(),
          let configuration = (configurationClass.perform(NSSelectorFromString("alloc"))?.takeUnretainedValue() as? NSObject)?
              .perform(NSSelectorFromString("initWithOrigin:"), with: origin)?.takeUnretainedValue() as? NSObject
    else { print("queue: could not build the request"); done(); return }
    configuration.setValue(request, forKey: "playbackQueueRequest")
    configuration.setValue(true, forKey: "requestPlaybackQueue")
    configuration.setValue(true, forKey: "singleShot")
    guard let controller = (controllerClass.perform(NSSelectorFromString("alloc"))?.takeUnretainedValue() as? NSObject)?
        .perform(NSSelectorFromString("initWithConfiguration:"), with: configuration)?.takeUnretainedValue() as? NSObject
    else { print("queue: could not build the controller"); done(); return }
    let completion: @convention(block) (AnyObject?, AnyObject?) -> Void = { response, error in
        if let error { print("\(stamp()) queue: error \(error)"); done(); return }
        let items = ((response as? NSObject)?.value(forKey: "playbackQueue") as? NSObject)?
            .value(forKey: "contentItems") as? [NSObject] ?? []
        print("\(stamp()) queue: \(items.count) item(s)")
        for (index, item) in items.enumerated() {
            let title = (item.value(forKey: "metadata") as? NSObject)?.value(forKey: "title") as? String ?? "?"
            print("  \(index): \(title)")
        }
        done()
    }
    controller.perform(NSSelectorFromString("performRequestWithCompletion:"), with: completion)
}
queue()

DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
    print("\(stamp()) timed out with \(pending) answer(s) missing"); exit(2)
}
RunLoop.main.run()
