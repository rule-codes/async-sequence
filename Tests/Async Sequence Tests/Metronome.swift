#if Clock
    import Async_Sequence_Clock
    import Async_Sequence_Operators
    import Clock_Concurrency

    struct Ticks: DurationProtocol, Hashable {
        var count: Int

        static let zero = Ticks(count: 0)

        static func + (lhs: Ticks, rhs: Ticks) -> Ticks { Ticks(count: lhs.count + rhs.count) }
        static func - (lhs: Ticks, rhs: Ticks) -> Ticks { Ticks(count: lhs.count - rhs.count) }
        static func * (lhs: Ticks, rhs: Int) -> Ticks { Ticks(count: lhs.count * rhs) }
        static func / (lhs: Ticks, rhs: Int) -> Ticks { Ticks(count: lhs.count / rhs) }
        static func / (lhs: Ticks, rhs: Ticks) -> Double { Double(lhs.count) / Double(rhs.count) }
        static func < (lhs: Ticks, rhs: Ticks) -> Bool { lhs.count < rhs.count }
    }

    final class Metronome: Sendable {
        let suspensions = Clock.Test.Suspensions<Instant>(now: Instant(tick: 0))
        let sleepers = Driven<Int>.Control(isDeaf: false)
        let sleeps = AsyncStream.makeStream(of: Void.self)

        struct Instant: InstantProtocol {
            var tick: Int

            func advanced(by duration: Ticks) -> Instant { Instant(tick: tick + duration.count) }
            func duration(to other: Instant) -> Ticks { Ticks(count: other.tick - tick) }
            static func < (lhs: Instant, rhs: Instant) -> Bool { lhs.tick < rhs.tick }
        }
    }

    extension Metronome: Clock.`Protocol` {
        typealias Duration = Ticks

        var now: Instant { suspensions.now }

        nonisolated(nonsending)
            func sleep(until deadline: Instant, tolerance: Ticks?) async throws
        {
            sleepers.change { $0.running += 1 }
            defer { sleepers.change { $0.running -= 1 } }
            sleeps.continuation.yield()
            try await suspensions.wait(until: deadline) { deadline <= $0 }
        }

        func advance(_ count: Int) async {
            await suspensions.advance(to: now.advanced(by: Ticks(count: count)))
        }

        func sleeping() async {
            for await _ in sleeps.stream { return }
        }
    }
#endif
