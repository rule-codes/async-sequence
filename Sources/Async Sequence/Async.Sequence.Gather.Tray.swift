#if !hasFeature(Embedded)

    import Async_Semaphore
    import _Concurrency

    extension Async.Sequence.Gather {
        final class Tray<Instant: InstantProtocol> {
            let limit: Async.Sequence.Limit<Instant>?
            let add: @Sendable (inout Output?, Base.Element) async -> Bool
            let outlet: Async.Sequence.Outlet<Output, Base.Failure>

            // SAFETY: the permit guards no state: it is the room for one output that the reader has not taken yet.
            let room = Async.Semaphore(capacity: .one)
            // SAFETY: a call holds the one permit for its whole body, which keeps the calls whole and in their order across an await, which neither Mutex nor an actor, which is reentrant, can do.
            let turn = Async.Semaphore(capacity: .one)
            // SAFETY: the permit guards no state: each one tells the timer that an output waits for its time.
            let due = Async.Semaphore(capacity: .one)

            var held: Output?
            var deadline: Instant?
            var isTiming = false
            var isOver = false

            init(
                limit: Async.Sequence.Limit<Instant>?,
                add: @escaping @Sendable (inout Output?, Base.Element) async -> Bool,
                outlet: Async.Sequence.Outlet<Output, Base.Failure>
            ) {
                self.limit = limit
                self.add = add
                self.outlet = outlet
            }
        }
    }

    // SAFETY: each method holds the one permit of `turn` for its whole body, so one call at a time reaches the variables.
    extension Async.Sequence.Gather.Tray: @unchecked Sendable where Instant: Sendable {}

    extension Async.Sequence.Gather.Tray {
        func take(_ element: Base.Element) async {
            do throws(Async.Semaphore.Error) { try await turn.wait() } catch { return }
            defer { turn.signal() }
            guard !isOver, !Task.isCancelled else { return }
            if isPast(deadline) { await give() }
            guard limit?.measure != .rest || deadline == nil || isPast(deadline) else { return }
            let isNew = held == nil
            var output = held.take()
            let isFull = await add(&output, element)
            held = output
            if isNew || limit?.measure == .pause { deadline = limit.map { $0.now().advanced(by: $0.duration) } }
            if isFull { await give() }
            if held != nil, deadline != nil, !isTiming {
                isTiming = true
                due.signal()
            }
        }

        func flush() async {
            do throws(Async.Semaphore.Error) { try await turn.wait() } catch { return }
            defer { turn.signal() }
            guard !isOver, !Task.isCancelled else { return }
            await give()
        }

        func end(_ error: Base.Failure?) async {
            do throws(Async.Semaphore.Error) { try await turn.wait() } catch { return }
            defer { turn.signal() }
            guard !isOver, !Task.isCancelled else { return }
            if error == nil { await give() }
            held = nil
            isOver = true
            outlet.offer(.over(error))
        }

        func awaited() async -> Instant? {
            do throws(Async.Semaphore.Error) { try await turn.wait() } catch { return nil }
            defer { turn.signal() }
            guard !isOver, held != nil, let deadline else {
                isTiming = false
                return nil
            }
            return deadline
        }

        func ring() async {
            do throws(Async.Semaphore.Error) { try await turn.wait() } catch { return }
            defer { turn.signal() }
            guard !isOver, !Task.isCancelled else { return }
            if isPast(deadline) { await give() }
        }

        private func give() async {
            guard let output = held.take() else { return }
            do throws(Async.Semaphore.Error) { try await room.wait() } catch { return }
            outlet.offer(.value(output, room))
        }

        private func isPast(_ deadline: Instant?) -> Bool {
            guard let limit, let deadline else { return false }
            return deadline <= limit.now()
        }
    }

#endif
