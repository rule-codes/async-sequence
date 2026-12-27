#if !hasFeature(Embedded)

    import Lock
    import _Concurrency

    extension Async.Sequence {
        // SAFETY: the newest value stands in a lock, and what a demand holds is constant.
        final class Newest<Value: Sendable>: Demand, @unchecked Sendable {
            // SAFETY: a source's task writes the arrival and the reader takes it, both in synchronous code, and it is any value, which an atomic cannot hold.
            private let state = Lock(State())

            override init() {}
        }
    }

    extension Async.Sequence.Newest {
        convenience init<Base: AsyncSequence, Failure: Swift.Error>(
            for _: Async.Sequence.Source<Base, Failure>
        ) where Base.Element == Value {
            self.init()
        }

        var value: Value? { state.withLock { $0.value } }

        var isEmpty: Bool { state.withLock { $0.isEmpty } }

        @discardableResult
        func arrive(_ value: Value) -> Bool {
            state.withLock { state in
                defer { state.isEmpty = false }
                state.arrival = value
                return state.isEmpty
            }
        }

        @discardableResult
        func advance() -> Bool {
            state.withLock { state in
                guard let arrival = state.arrival.take() else { return false }
                state.value = arrival
                return true
            }
        }

        func current() throws(Async.Sequence.Missing) -> Value {
            guard let value else { throw Async.Sequence.Missing() }
            return value
        }
    }

#endif
