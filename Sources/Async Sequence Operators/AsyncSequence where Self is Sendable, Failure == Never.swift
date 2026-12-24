#if !hasFeature(Embedded)

    public import Async_Sequence
    public import _Concurrency

    extension AsyncSequence where Self: Sendable, Failure == Never {

        public func source<E: Swift.Error>() -> Async.Sequence.Source<Self, E> {
            source { (_: Never) -> E in }
        }
    }

#endif
