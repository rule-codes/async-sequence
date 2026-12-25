#if Clock && !hasFeature(Embedded)
    public import Async_Sequence
    public import Clock_Concurrency

    extension Async.Sequence.Gather {

        public init<Timer: Clock.`Protocol`>(
            base: Base,
            stretch: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer,
            reducing reduce: @escaping @Sendable (Output?, Base.Element) async -> Output
        ) {
            self.init(
                base: base,
                limit: Async.Sequence.Limit(.stretch, stretch, tolerance: tolerance, clock: clock)
            ) { held, element in
                held = await reduce(held.take(), element)
                return false
            }
        }
    }
#endif
