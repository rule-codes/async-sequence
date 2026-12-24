#if Clock
    import Async_Sequence_Clock
    import Clock_Concurrency

    struct Alarm: Sendable {
        let clock = Clock.Test()
        let sleepers = Driven<Int>.Control(isDeaf: false)
    }

    extension Alarm: Clock.`Protocol` {
        typealias Instant = Clock.Test.Instant
        typealias Duration = Clock.Test.Duration

        var now: Instant { clock.now }
        var minimumResolution: Duration { clock.minimumResolution }

        nonisolated(nonsending)
            func sleep(until deadline: Instant, tolerance: Duration?) async throws
        {
            sleepers.change { $0.running += 1 }
            defer { sleepers.change { $0.running -= 1 } }
            try await clock.sleep(until: deadline, tolerance: tolerance)
        }

        func advance(by duration: Duration) async { await clock.advance(by: duration) }
    }
#endif
