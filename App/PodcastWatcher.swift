import Foundation
import NowPlayingCore

/// Runs the podcast watcher script (podcasts plan, ADR-0003) for as long as
/// the app runs: reads its lines as podcast readings and passes it control
/// presses. Restarts it after 5 s, 30 s, then every 5 minutes if it exits.
/// Main thread only.
final class PodcastWatcher {
    static let interpreter = URL(fileURLWithPath: "/usr/bin/swift")
    static let restartDelays: [TimeInterval] = [5, 30, 300]

    /// Called with each line's reading: nil when Podcasts is not the
    /// now-playing app, the line is malformed, or the watcher has stopped.
    var onReading: ((PodcastReading?) -> Void)?

    private var process: Process?
    private var input: FileHandle?
    private var buffer = Data()
    private var failures = 0
    private var stopped = false

    func start() {
        stopped = false
        guard process == nil else { return }
        guard FileManager.default.isExecutableFile(atPath: Self.interpreter.path) else {
            Log.podcasts.error("watcher not started: swift interpreter not installed")
            return
        }
        guard let script = installScript() else { return }

        let process = Process()
        process.executableURL = Self.interpreter
        process.arguments = [script.path]
        let stdin = Pipe(), stdout = Pipe(), stderr = Pipe()
        process.standardInput = stdin
        process.standardOutput = stdout
        process.standardError = stderr

        stdout.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty else { handle.readabilityHandler = nil; return }
            DispatchQueue.main.async { self?.received(data) }
        }
        stderr.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            guard !data.isEmpty else { handle.readabilityHandler = nil; return }
            Log.podcasts.error("watcher: \(String(decoding: data, as: UTF8.self), privacy: .public)")
        }
        process.terminationHandler = { [weak self] finished in
            let status = finished.terminationStatus
            DispatchQueue.main.async { self?.exited(status: status) }
        }

        do {
            try process.run()
        } catch {
            Log.podcasts.error("watcher could not start: \(error.localizedDescription, privacy: .public)")
            scheduleRestart()
            return
        }
        self.process = process
        input = stdin.fileHandleForWriting
        Log.podcasts.info("watcher started, pid \(process.processIdentifier, privacy: .public)")
    }

    func stop() {
        stopped = true
        try? input?.close()
        process?.terminate()
        process = nil
        input = nil
    }

    /// Sends a MediaRemote command number to the now-playing app.
    func send(_ command: UInt32) {
        guard let input else {
            Log.podcasts.error("command \(command, privacy: .public) dropped: watcher not running")
            return
        }
        do {
            try input.write(contentsOf: Data("\(command)\n".utf8))
        } catch {
            Log.podcasts.error("command \(command, privacy: .public) not sent: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func received(_ data: Data) {
        buffer.append(data)
        while let newline = buffer.firstIndex(of: 0x0A) {
            let line = buffer[buffer.startIndex..<newline]
            buffer.removeSubrange(buffer.startIndex...newline)
            failures = 0
            let reading = PodcastLineParser.parse(Data(line), now: Date())
            Log.podcasts.info("""
                watcher line: podcast=\(reading != nil, privacy: .public) \
                playing=\(reading?.playing ?? false, privacy: .public) \
                "\(reading?.title ?? "-", privacy: .public)" \
                upNext=\(reading?.queue.count ?? 0 > 1, privacy: .public)
                """)
            onReading?(reading)
        }
    }

    private func exited(status: Int32) {
        process = nil
        input = nil
        buffer.removeAll()
        onReading?(nil)
        guard !stopped else { return }
        Log.podcasts.error("watcher exited with status \(status, privacy: .public)")
        scheduleRestart()
    }

    private func scheduleRestart() {
        let delay = Self.restartDelays[min(failures, Self.restartDelays.count - 1)]
        failures += 1
        Log.podcasts.info("restarting watcher in \(Int(delay), privacy: .public) s")
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, !self.stopped else { return }
            self.start()
        }
    }

    /// The interpreter takes the program from a file here, because its
    /// standard input carries commands. Xcode will not copy a .swift file as
    /// a resource, so the bundled .swiftscript is copied to a .swift file.
    private func installScript() -> URL? {
        guard let bundled = Bundle.main.url(forResource: "podcast-watcher", withExtension: "swiftscript"),
              let directory = SharedContainer.url() else {
            Log.podcasts.error("watcher not started: script missing from the app bundle")
            return nil
        }
        let target = directory.appendingPathComponent("podcast-watcher.swift")
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let source = try Data(contentsOf: bundled)
            if (try? Data(contentsOf: target)) != source {
                try source.write(to: target, options: .atomic)
            }
            return target
        } catch {
            Log.podcasts.error("watcher not started: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }
}
