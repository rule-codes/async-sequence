#if Clock && !hasFeature(Embedded)
    public import Async_Sequence
    public import Clock_Concurrency

    extension Async.Sequence.Gather where Output == Base.Element {

        public init<Timer: Clock.`Protocol`>(
            base: Base,
            pause: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer
        ) {
            self.init(
                base: base,
                limit: Async.Sequence.Limit(.pause, pause, tolerance: tolerance, clock: clock)
            ) { held, element in
                held = element
                return false
            }
        }

        public init<Timer: Clock.`Protocol`>(
            base: Base,
            stretch: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer,
            keeping kept: Async.Sequence.Kept
        ) {
            self.init(
                base: base,
                limit: Async.Sequence.Limit(kept == .first ? .rest : .stretch, stretch, tolerance: tolerance, clock: clock)
            ) { held, element in
                held = element
                return kept == .first
            }
        }
    }
#endif
