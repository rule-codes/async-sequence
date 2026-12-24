#if !hasFeature(Embedded)

    import Async_Semaphore
    public import _Concurrency

    extension Async.Sequence {
        public struct Merge<First: AsyncSequence & Sendable, Second: AsyncSequence & Sendable>: Sendable
        where First.Element: Sendable, First.Element == Second.Element, First.Failure == Second.Failure {
            let first: First
            let second: Second

            public init(first: First, second: Second) {
                self.first = first
                self.second = second
            }
        }
    }

    extension Async.Sequence.Merge: AsyncSequence {
        public typealias Element = First.Element

        public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
            Async.Sequence.Sealed(Iterator(base: self))
        }
    }

    extension Async.Sequence.Merge {
        func start() -> Async.Sequence.Feed<First.Element, First.Failure> {
            Async.Sequence.Feed { [first, second] outlet in
                await outlet.join([
                    { outlet in await outlet.forward(first, at: Async.Semaphore(capacity: .one)) { $0 } },
                    { outlet in await outlet.forward(second, at: Async.Semaphore(capacity: .one)) { $0 } },
                ])
            }
        }
    }

#endif
