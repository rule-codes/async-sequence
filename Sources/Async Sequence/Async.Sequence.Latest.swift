#if !hasFeature(Embedded)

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
        func start(_ newest: Async.Sequence.Newest<Other.Element>) -> Async.Sequence.Feed<Base.Element, Base.Failure> {
            Async.Sequence.Feed { [base, other] outlet in
                outlet.hold(
                    Task {
                        outlet.hold(
                            Task {
                                let error = await other.drain(at: newest) { element in
                                    newest.arrive(element)
                                    newest.signal()
                                } ended: {
                                    outlet.offer(.end(newest))
                                }
                                outlet.leave(error)
                            }
                        )
                        await outlet.pull(base)
                    }
                )
            }
        }
    }

    extension Async.Sequence.Latest: Swift.Equatable where Base: Swift.Equatable, Other: Swift.Equatable {}
    extension Async.Sequence.Latest: Swift.Hashable where Base: Swift.Hashable, Other: Swift.Hashable {}
#endif
