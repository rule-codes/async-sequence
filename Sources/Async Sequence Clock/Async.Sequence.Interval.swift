#if Clock && !hasFeature(Embedded)
    public import Async_Sequence
    public import Clock_Concurrency

    extension Async.Sequence {
        public struct Interval<Timer: Clock.`Protocol`>: Sendable {
            let duration: Timer.Duration
            let tolerance: Timer.Duration?
            let clock: Timer
            let missed: Missed

            public init?(
                every duration: Timer.Duration,
                tolerance: Timer.Duration? = nil,
                clock: Timer,
                missed: Missed = .skipped
            ) {
                guard duration > .zero else { return nil }
                self.duration = duration
                self.tolerance = tolerance
                self.clock = clock
                self.missed = missed
            }
        }
    }

    extension Async.Sequence.Interval {
        func beat(_ step: Timer.Duration, after instant: Timer.Instant) -> Timer.Instant {
            instant.advanced(by: step)
        }

        func missed(from instant: Timer.Instant, to now: Timer.Instant) -> Timer.Duration {
            duration * Swift::max(1, Int(exactly: (instant.duration(to: now) / duration).rounded(.down)) ?? .max)
        }
    }

    extension Async.Sequence.Interval: AsyncSequence {
        public typealias Element = Timer.Instant

        public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
            Async.Sequence.Sealed(Iterator(base: self))
        }
    }
#endif
