#if !hasFeature(Embedded)

    import Lock
    import _Concurrency

    extension Async.Sequence {
        final class Newest<Value: Sendable>: Demand {
            private let permit = Permit()

            // SAFETY: a source's task writes the arrival and the reader takes it, both in synchronous code, and it is any value, which an atomic cannot hold.
            private let state = Lock(State())

            init() {}
        }
    }

    extension Async.Sequence.Newest {
        convenience init<Base: AsyncSequence, Failure: Swift.Error>(
            for _: Async.Sequence.Source<Base, Failure>
        ) where Base.Element == Value {
            self.init()
        }

        var isShutdown: Bool { permit.isShutdown }

        func signal() { permit.signal() }

        func shutdown() { permit.shutdown() }

        @inline(__always)
        nonisolated(nonsending) func granted() async -> Bool { await permit.granted() }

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

        func advance(if isAsked: Bool, _ isChanged: inout Bool) {
            if isAsked, advance() { isChanged = true }
        }

        func tally(_ count: inout Int) { count += 1 }

        func end(if isEnded: Bool) throws(Async.Sequence.Missing) {
            if isEnded, isEmpty { throw Async.Sequence.Missing() }
        }

        @inline(__always)
        nonisolated(nonsending) func wait<Failure: Swift.Error>(
            on feed: Async.Sequence.Feed<Void, Failure>,
            _ isWhole: inout Bool
        ) async throws(Failure) {
            guard isWhole else { return }
            guard case .value = try await feed.next() else {
                isWhole = false
                return
            }
        }

        func next(if isWhole: Bool) throws(Async.Sequence.Missing) -> Value {
            guard isWhole, advance() else { throw Async.Sequence.Missing() }
            return try current()
        }

        func current() throws(Async.Sequence.Missing) -> Value {
            guard let value else { throw Async.Sequence.Missing() }
            return value
        }
    }

#endif
