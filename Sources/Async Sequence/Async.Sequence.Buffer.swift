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

        public func makeAsyncIterator() -> Iterator {
            Iterator(feed: Async.Sequence.Feed { start($0) })
        }
    }

    extension Async.Sequence.Buffer {
        func start(_ outlet: Async.Sequence.Outlet<Base.Element, Base.Failure>) {
            outlet.hold(
                Task { [base, bound] in
                    let error = await base.drain { element in
                        while !outlet.offer(.value(element), within: bound), case .waiting = bound {
                            guard await outlet.room.granted() else { return }
                        }
                    } ended: {
                    }
                    outlet.leave(error)
                }
            )
        }
    }

    extension Async.Sequence.Buffer: Swift.Equatable where Base: Swift.Equatable {}
    extension Async.Sequence.Buffer: Swift.Hashable where Base: Swift.Hashable {}
#endif
