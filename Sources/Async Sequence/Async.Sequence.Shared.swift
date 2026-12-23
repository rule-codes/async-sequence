#if !hasFeature(Embedded)

    public import Async_Broadcast
    import Cardinal
    public import _Concurrency

    extension Async.Sequence {
        public struct Shared<Base: AsyncSequence & Sendable>: Sendable
        where Base.Element: Sendable {
            let hub: Hub

            init(
                base: Base,
                start: Async.Sequence.Start,
                replay: Cardinal,
                bound: Async.Broadcast<Base.Element, Base.Failure>.Bound,
                onLoss: (@Sendable (Async.Broadcast<Base.Element, Base.Failure>.Loss) -> Void)?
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
