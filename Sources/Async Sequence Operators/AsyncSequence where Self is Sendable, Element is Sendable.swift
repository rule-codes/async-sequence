#if !hasFeature(Embedded)

    public import Async_Sequence
    public import Async_Broadcast
    public import Cardinal
    public import _Concurrency

    extension AsyncSequence where Self: Sendable, Element: Sendable {

        public func buffered(_ bound: Async.Sequence.Bound) -> Async.Sequence.Buffer<Self> {
            Async.Sequence.Buffer(base: self, bound: bound)
        }

        public func shared(
            start: Async.Sequence.Start = .reader,
            replay: Cardinal = .zero,
            bound: Async.Broadcast<Element, Failure>.Bound,
            onLoss: (@Sendable (Async.Broadcast<Element, Failure>.Loss) -> Void)? = nil
        ) -> Async.Sequence.Shared<Self> {
            Async.Sequence.Shared(base: self, start: start, replay: replay, bound: bound, onLoss: onLoss)
        }

        public func merged<Other: AsyncSequence & Sendable>(
            with other: Other
        ) -> Async.Sequence.Merge<Element, Failure>
        where Other.Element == Element, Other.Failure == Failure {
            Async.Sequence.Merge(first: self, second: other)
        }

        public func merged<Second: AsyncSequence & Sendable, Third: AsyncSequence & Sendable>(
            with second: Second,
            _ third: Third
        ) -> Async.Sequence.Merge<Element, Failure>
        where Second.Element == Element, Second.Failure == Failure, Third.Element == Element, Third.Failure == Failure {
            Async.Sequence.Merge(first: self, second: second, third: third)
        }

        public func zipped<Other: AsyncSequence & Sendable>(
            with other: Other
        ) -> Async.Sequence.Zip<Failure, Self, Other>
        where Other.Element: Sendable, Other.Failure == Failure {
            Async.Sequence.Zip(source { $0 }, other.source { $0 })
        }

        public func zipped<Second: AsyncSequence & Sendable, Third: AsyncSequence & Sendable>(
            with second: Second,
            _ third: Third
        ) -> Async.Sequence.Zip<Failure, Self, Second, Third>
        where Second.Element: Sendable, Second.Failure == Failure, Third.Element: Sendable, Third.Failure == Failure {
            Async.Sequence.Zip(source { $0 }, second.source { $0 }, third.source { $0 })
        }

        public func combined<Other: AsyncSequence & Sendable>(
            with other: Other
        ) -> Async.Sequence.Combine<Failure, Self, Other>
        where Other.Element: Sendable, Other.Failure == Failure {
            Async.Sequence.Combine(source { $0 }, other.source { $0 })
        }

        public func combined<Second: AsyncSequence & Sendable, Third: AsyncSequence & Sendable>(
            with second: Second,
            _ third: Third
        ) -> Async.Sequence.Combine<Failure, Self, Second, Third>
        where Second.Element: Sendable, Second.Failure == Failure, Third.Element: Sendable, Third.Failure == Failure {
            Async.Sequence.Combine(source { $0 }, second.source { $0 }, third.source { $0 })
        }

        public func latest<Other: AsyncSequence & Sendable>(
            from other: Other
        ) -> Async.Sequence.Latest<Self, Other>
        where Other.Element: Sendable, Other.Failure == Failure {
            Async.Sequence.Latest(base: self, other: other)
        }

        @inlinable
        public func sampled<Trigger: AsyncSequence & Sendable>(
            on trigger: Trigger
        ) -> Async.Sequence.Map<Async.Sequence.Latest<Trigger, Self>, Element>
        where Trigger.Element: Sendable, Trigger.Failure == Failure {
            Async.Sequence.Map(base: trigger.latest(from: self), transform: { $0.1 })
        }

        public func chunked<Signal: AsyncSequence & Sendable>(
            count: Cardinal? = nil,
            until signal: Signal
        ) -> Async.Sequence.Gather<Self, [Element]>
        where Signal.Failure == Failure {
            Async.Sequence.Gather(base: self, count: count, until: signal)
        }
    }

#endif

#if Clock && !hasFeature(Embedded)
    public import Async_Sequence_Clock
    public import Clock_Concurrency

    extension AsyncSequence where Self: Sendable, Element: Sendable {

        public func debounced<Timer: Clock.`Protocol`>(
            for pause: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer
        ) -> Async.Sequence.Gather<Self, Element> {
            Async.Sequence.Gather(base: self, pause: pause, tolerance: tolerance, clock: clock)
        }

        public func throttled<Timer: Clock.`Protocol`>(
            for stretch: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer,
            keeping kept: Async.Sequence.Kept
        ) -> Async.Sequence.Gather<Self, Element> {
            Async.Sequence.Gather(base: self, stretch: stretch, tolerance: tolerance, clock: clock, keeping: kept)
        }

        public func throttled<Timer: Clock.`Protocol`, Output: Sendable>(
            for stretch: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer,
            reducing reduce: @escaping @Sendable (Output?, Element) async -> Output
        ) -> Async.Sequence.Gather<Self, Output> {
            Async.Sequence.Gather(base: self, stretch: stretch, tolerance: tolerance, clock: clock, reducing: reduce)
        }

        public func chunked<Timer: Clock.`Protocol`>(
            count: Cardinal? = nil,
            for stretch: Timer.Duration,
            tolerance: Timer.Duration? = nil,
            clock: Timer
        ) -> Async.Sequence.Gather<Self, [Element]> {
            Async.Sequence.Gather(base: self, count: count, stretch: stretch, tolerance: tolerance, clock: clock)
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
                count: count,
                stretch: stretch,
                tolerance: tolerance,
                clock: clock,
                until: signal
            )
        }
    }
#endif
