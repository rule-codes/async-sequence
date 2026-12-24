#if !hasFeature(Embedded)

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
        ) -> Async.Sequence.Merge<Self, Other>
        where Other.Element == Element, Other.Failure == Failure {
            Async.Sequence.Merge(first: self, second: other)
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
            Async.Sequence.Map(base: trigger.latest(from: self), transform: .sync { $0.1 })
        }

        public func chunked<Signal: AsyncSequence & Sendable>(
            count: Cardinal? = nil,
            until signal: Signal
        ) -> Async.Sequence.Gather<Self, [Element]>
        where Signal.Failure == Failure {
            Async.Sequence.Gather(
                base: self,
                limit: Async.Sequence.Limit<ContinuousClock.Instant>?.none,
                until: signal,
                add: Async.Sequence.Gather<Self, [Element]>.piece(of: count)
            )
        }
    }

#endif
