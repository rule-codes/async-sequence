#if Clock && !hasFeature(Embedded)
    public import Async_Sequence
    public import Cardinal
    public import Clock_Concurrency

    extension AsyncSequence where Self: Sendable, Element: Sendable {

        public func debounced<Timer: Clock.`Protocol`>(
            for pause: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer
        ) -> Async.Sequence.Gather<Self, Element> {
            Async.Sequence.Gather(
                base: self,
                limit: Async.Sequence.Limit(.pause, pause, tolerance: tolerance, clock: clock)
            ) { held, element in
                held = element
                return false
            }
        }

        public func throttled<Timer: Clock.`Protocol`>(
            for stretch: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer,
            keeping kept: Async.Sequence.Kept
        ) -> Async.Sequence.Gather<Self, Element> {
            Async.Sequence.Gather(
                base: self,
                limit: Async.Sequence.Limit(kept == .first ? .rest : .stretch, stretch, tolerance: tolerance, clock: clock)
            ) { held, element in
                held = element
                return kept == .first
            }
        }

        public func throttled<Timer: Clock.`Protocol`, Output: Sendable>(
            for stretch: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer,
            reducing reduce: @escaping @Sendable (Output?, Element) async -> Output
        ) -> Async.Sequence.Gather<Self, Output> {
            Async.Sequence.Gather(
                base: self,
                limit: Async.Sequence.Limit(.stretch, stretch, tolerance: tolerance, clock: clock)
            ) { held, element in
                held = await reduce(held.take(), element)
                return false
            }
        }

        public func chunked<Timer: Clock.`Protocol`>(
            count: Cardinal? = nil,
            for stretch: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer
        ) -> Async.Sequence.Gather<Self, [Element]> {
            Async.Sequence.Gather(
                base: self,
                limit: Async.Sequence.Limit(.stretch, stretch, tolerance: tolerance, clock: clock),
                add: Async.Sequence.Gather<Self, [Element]>.piece(of: count)
            )
        }

        public func chunked<Timer: Clock.`Protocol`, Signal: AsyncSequence & Sendable>(
            count: Cardinal? = nil,
            for stretch: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer,
            until signal: Signal
        ) -> Async.Sequence.Gather<Self, [Element]>
        where Signal.Failure == Failure {
            Async.Sequence.Gather(
                base: self,
                limit: Async.Sequence.Limit(.stretch, stretch, tolerance: tolerance, clock: clock),
                until: signal,
                add: Async.Sequence.Gather<Self, [Element]>.piece(of: count)
            )
        }
    }
#endif
