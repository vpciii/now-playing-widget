import Testing
@testable import NowPlayingCore

@Test("PW-SC-1: a watcher that prints nothing between two checks has hung")
func silentWatcherHasHung() {
    var health = PodcastWatcherHealth()
    health.started(at: 0)
    health.heardLine(at: 2)
    #expect(health.check() == .probe)
    // The probe is never answered.
    #expect(health.check() == .hung)
}

@Test("PW-SC-1: a watcher that never prints its first line has hung")
func watcherThatNeverStartsHasHung() {
    var health = PodcastWatcherHealth()
    health.started(at: 0)
    #expect(health.check() == .hung)
}

@Test("PW-SC-1: a restarted watcher is not credited with the last one's lines")
func restartedWatcherStartsAfresh() {
    var health = PodcastWatcherHealth()
    health.started(at: 0)
    health.heardLine(at: 2)
    _ = health.failed()
    health.started(at: 10)
    #expect(health.check() == .hung)
}

@Test("PW-SC-2: a watcher that answers every probe is never called hung, however long nothing changes")
func answeringWatcherIsLeftAlone() {
    var health = PodcastWatcherHealth()
    health.started(at: 0)
    health.heardLine(at: 2)
    for check in 1...1000 {
        #expect(health.check() == .probe)
        health.heardLine(at: Double(check) * PodcastWatcherHealth.checkInterval + 0.1)
    }
}

@Test("PW-SC-2: the probe is not a number any control sends")
func probeIsNotACommand() {
    #expect(!PlayerCommand.allCases.compactMap(\.mediaRemoteCommand).contains(PodcastWatcherHealth.probe))
}

@Test("PW-SC-3: a watcher that starts, prints a line and fails backs off to 5 minutes")
func backsOffDespiteFirstLine() {
    var health = PodcastWatcherHealth()
    var time = 0.0
    var delays: [Double] = []
    for _ in 1...5 {
        health.started(at: time)
        health.heardLine(at: time + 2)
        time += 3
        let delay = health.failed()
        delays.append(delay)
        time += delay
    }
    #expect(delays == [5, 30, 300, 300, 300])
}

@Test("PW-SC-4: a watcher still printing lines after 5 minutes starts again from the shortest wait; one just short does not")
func steadyRunForgetsFailures() {
    var health = PodcastWatcherHealth()
    health.started(at: 0)
    #expect(health.failed() == 5)

    health.started(at: 1000)
    health.heardLine(at: 1000 + PodcastWatcherHealth.steadyAfter - 1)
    #expect(health.failed() == 30)

    health.started(at: 2000)
    health.heardLine(at: 2000 + PodcastWatcherHealth.steadyAfter)
    #expect(health.failed() == 5)
}
