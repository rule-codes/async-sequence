#if !hasFeature(Embedded)

    public import Async_Broadcast
    public import Cardinal
    public import _Concurrency

    extension Async.Sequence {
        public struct Shared<Base: AsyncSequence & Sendable>: Sendable
        where Base.Element: Sendable {
            let hub: Hub

            public init(
                base: Base,
                start: Async.Sequence.Start = .reader,
                replay: Cardinal = .zero,
                bound: Async.Broadcast<Base.Element, Base.Failure>.Bound,
                onLoss: (@Sendable (Async.Broadcast<Base.Element, Base.Failure>.Loss) -> Void)? = nil
            ) {
                self.hub = Hub(base: base, start: start, replay: replay, bound: bound, onLoss: onLoss)
            }
        }
    }

    extension Async.Sequence.Shared {
        public func start() { hub.begin() }
    }

    extension Async.Sequence.Shared: AsyncSequence {
        public typealias Element = Base.Element

        public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
            Async.Sequence.Sealed(Iterator(reader: hub.join()))
        }
    }

#endif
