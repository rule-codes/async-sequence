#if !hasFeature(Embedded)

    import Async_Publication
    import Async_Semaphore
    public import _Concurrency

    extension Async.Sequence {
        public struct Latest<Base: AsyncSequence & Sendable, Other: AsyncSequence & Sendable>: Sendable
        where Base.Element: Sendable, Other.Element: Sendable, Base.Failure == Other.Failure {
            let base: Base
            let other: Other

            public init(base: Base, other: Other) {
                self.base = base
                self.other = other
            }
        }
    }

    extension Async.Sequence.Latest: AsyncSequence {
        public typealias Element = (Base.Element, Other.Element)

        public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
            Async.Sequence.Sealed(Iterator(base: self))
        }
    }

    extension Async.Sequence.Latest {
        func start(
            _ demand: Async.Semaphore,
            _ arrival: Async.Publication<Other.Element>
        ) -> Async.Sequence.Feed<Base.Element, Base.Failure> {
            Async.Sequence.Feed { [base, other] outlet in
                await outlet.join([
                    { outlet in await outlet.forward(base, at: Async.Semaphore(capacity: .one)) { $0 } },
                    { outlet in
                        await other.drain(at: demand) { element in
                            arrival.publish(element)
                            demand.signal()
                        } ended: {
                            outlet.offer(.end(demand))
                        }
                    },
                ])
            }
        }
    }

#endif
