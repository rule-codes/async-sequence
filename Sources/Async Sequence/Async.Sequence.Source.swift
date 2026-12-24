#if !hasFeature(Embedded)

    public import _Concurrency

    extension Async.Sequence {
        public struct Source<Base: AsyncSequence & Sendable, Failure: Swift.Error>: Sendable {
            let base: Base
            let transform: @Sendable (Base.Failure) -> Failure

            public init(base: Base, transform: @escaping @Sendable (Base.Failure) -> Failure) {
                self.base = base
                self.transform = transform
            }
        }
    }

    extension Async.Sequence.Source: AsyncSequence {
        public typealias Element = Base.Element

        public func makeAsyncIterator() -> Async.Sequence.Sealed<Async.Sequence.Failing<Base, Failure>.Iterator> {
            Async.Sequence.Failing(base: base, transform: transform).makeAsyncIterator()
        }
    }

#endif
