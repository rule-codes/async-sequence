#if !hasFeature(Embedded)

    public import _Concurrency

    extension Async.Sequence {
        public struct Combine<Failure: Swift.Error, each Base: AsyncSequence & Sendable>: Sendable
        where repeat (each Base).Element: Sendable {
            let bases: (repeat Async.Sequence.Source<each Base, Failure>)

            public init(_ base: repeat Async.Sequence.Source<each Base, Failure>) {
                self.bases = (repeat each base)
            }
        }
    }

    extension Async.Sequence.Combine: AsyncSequence {
        public typealias Element = (repeat (each Base).Element)

        public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
            Async.Sequence.Sealed(Iterator(bases: (repeat each bases)))
        }
    }

#endif
