#if Clock && !hasFeature(Embedded)
    public import Async_Sequence
    public import Clock_Concurrency

    extension Async.Sequence {
        public struct Interval<Timer: Clock.`Protocol`>: Sendable {
            let duration: Timer.Duration
            let tolerance: Timer.Duration?
            let clock: Timer
            let missed: Missed

            public init(
                every duration: Timer.Duration,
                tolerance: Timer.Duration? = nil,
                clock: Timer,
                missed: Missed = .skipped
            ) {
                precondition(duration > .zero)
                self.duration = duration
                self.tolerance = tolerance
                self.clock = clock
                self.missed = missed
            }
        }
    }

    extension Async.Sequence.Interval: AsyncSequence {
        public typealias Element = Timer.Instant

        public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
            Async.Sequence.Sealed(Iterator(base: self))
        }
    }
#endif
