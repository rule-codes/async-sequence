#if !hasFeature(Embedded)

    public import _Concurrency

    extension Async.Sequence {
        public struct Buffer<Base: AsyncSequence & Sendable>: Sendable
        where Base.Element: Sendable {
            let base: Base

            let bound: Async.Sequence.Bound

            public init(base: Base, bound: Async.Sequence.Bound) {
                self.base = base
                self.bound = bound
            }
        }
    }

    extension Async.Sequence.Buffer: AsyncSequence {
        public typealias Element = Base.Element

        public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
            Async.Sequence.Sealed(Iterator(ahead: Ahead(base: base, bound: bound)))
        }
    }

#endif
