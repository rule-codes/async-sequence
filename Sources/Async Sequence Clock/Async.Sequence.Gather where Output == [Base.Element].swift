#if Clock && !hasFeature(Embedded)
    public import Async_Sequence
    public import Cardinal
    public import Clock_Concurrency

    extension Async.Sequence.Gather where Output == [Base.Element] {

        public init<Timer: Clock.`Protocol`>(
            base: Base,
            count: Cardinal? = nil,
            stretch: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer
        ) {
            self.init(
                base: base,
                limit: Async.Sequence.Limit(.stretch, stretch, tolerance: tolerance, clock: clock),
                add: Self.piece(of: count)
            )
        }

        public init<Timer: Clock.`Protocol`, Signal: AsyncSequence & Sendable>(
            base: Base,
            count: Cardinal? = nil,
            stretch: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer,
            until signal: Signal
        ) where Signal.Failure == Base.Failure {
            self.init(
                base: base,
                limit: Async.Sequence.Limit(.stretch, stretch, tolerance: tolerance, clock: clock),
                until: signal,
                add: Self.piece(of: count)
            )
        }
    }
#endif
