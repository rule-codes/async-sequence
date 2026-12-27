#if Clock
    import Async_Sequence_Clock
    import Clock_Concurrency
    import Synchronization

    final class Hand: Sendable {
        // SAFETY: `now` is synchronous by `Clock.Protocol`, so no actor can hold it.
        private let time = Mutex(Swift.Duration.zero)
        let sleeping: Driven<Int>.Control?

        init(sleeping: Driven<Int>.Control? = nil) { self.sleeping = sleeping }

        struct Instant: InstantProtocol {
            var offset: Swift.Duration

            func advanced(by duration: Swift.Duration) -> Instant { Instant(offset: offset + duration) }
            func duration(to other: Instant) -> Swift.Duration { other.offset - offset }
            static func < (lhs: Instant, rhs: Instant) -> Bool { lhs.offset < rhs.offset }
        }

        func set(_ offset: Swift.Duration) { time.withLock { $0 = offset } }
    }

    extension Hand: Clock.`Protocol` {
        typealias Duration = Swift.Duration

        var now: Instant { Instant(offset: time.withLock { $0 }) }

        nonisolated(nonsending)
            func sleep(until deadline: Instant, tolerance: Swift.Duration?) async throws
        {
            _ = await sleeping?.take()
        }
    }
#endif
