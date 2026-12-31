import Foundation

/// Decides when the podcast watcher has hung and how long to wait before
/// starting it again (podcast watcher recovery spec). The host app runs the
/// process and the timers; this only keeps count.
///
/// Every `checkInterval` the host app calls `check()`. If the watcher printed
/// a line since the last check it is asked for another; if it printed none,
/// it has hung.
///
/// Times are seconds on a clock that stops while the Mac sleeps, so that
/// sleep counts neither as silence nor as time spent running.
public struct PodcastWatcherHealth: Equatable, Sendable {
    /// Sent to the watcher on the same input as the MediaRemote commands. It
    /// answers by reading everything again and printing a line.
    public static let probe: UInt32 = 0
    /// How long the watcher has to print its first line, and to answer each
    /// probe. Starting takes about 2 s and an answer well under 1 s, so this
    /// leaves room for a busy Mac.
    public static let checkInterval: TimeInterval = 30
    /// The wait before each restart in a row; the last one repeats.
    public static let restartDelays: [TimeInterval] = [5, 30, 300]
    /// How long a run must still be printing lines before earlier failures
    /// are forgotten. One line proves little: the watcher prints one as it
    /// starts, so a watcher that starts and dies would never back off.
    public static let steadyAfter: TimeInterval = 300

    public enum Check: Equatable, Sendable {
        /// Working so far: send `probe`, and check again after `checkInterval`.
        case probe
        /// Nothing heard since the last check: stop it and start another.
        case hung
    }

    private var startedAt: TimeInterval = 0
    private var heardSinceCheck = false
    private var failures = 0

    public init() {}

    /// The watcher has been started.
    public mutating func started(at time: TimeInterval) {
        startedAt = time
        heardSinceCheck = false
    }

    /// The watcher printed a line, whatever it says.
    public mutating func heardLine(at time: TimeInterval) {
        heardSinceCheck = true
        if time - startedAt >= Self.steadyAfter { failures = 0 }
    }

    public mutating func check() -> Check {
        defer { heardSinceCheck = false }
        return heardSinceCheck ? .probe : .hung
    }

    /// The watcher exited, hung or could not be started. Returns how long to
    /// wait before starting it again.
    public mutating func failed() -> TimeInterval {
        let delay = Self.restartDelays[min(failures, Self.restartDelays.count - 1)]
        failures += 1
        return delay
    }
}
