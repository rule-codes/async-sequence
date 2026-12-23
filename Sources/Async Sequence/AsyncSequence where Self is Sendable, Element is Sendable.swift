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
    }

#endif
