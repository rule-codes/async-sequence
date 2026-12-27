#if !hasFeature(Embedded)

    import _Concurrency

    extension Async.Sequence.Gather {
        final class Tray<Timer: _Concurrency::Clock> {
            let limit: Async.Sequence.Limit<Timer>?
            let add: @Sendable (inout Output?, Base.Element) async -> Bool
            let outlet: Async.Sequence.Outlet<Output, Base.Failure>

            // SAFETY: a call holds the one permit for its whole body, which keeps the calls whole and in their order across an await, which neither Mutex nor an actor, which is reentrant, can do.
            let turn = Async.Sequence.Permit()
            let due = Async.Sequence.Permit(.idle)

            var held: Output?
            var deadline: Timer.Instant?
            var isTiming = false
            var isOver = false

            init(
                limit: Async.Sequence.Limit<Timer>?,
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
    extension Async.Sequence.Gather.Tray: @unchecked Sendable where Timer: Sendable {}

    extension Async.Sequence.Gather.Tray {
        func take(_ element: Base.Element) async {
            guard await turn.granted() else { return }
            defer { turn.signal() }
            guard !isOver, !Task.isCancelled else { return }
            if isPast(deadline) { await give() }
            guard limit?.measure != .rest || deadline == nil || isPast(deadline) else { return }
            let isNew = held == nil
            var output = held.take()
            let isFull = await add(&output, element)
            held = output
            if isNew || limit?.measure == .pause { deadline = limit?.deadline }
            if isFull { await give() }
            if held != nil, deadline != nil, !isTiming {
                isTiming = true
                due.signal()
            }
        }

        func flush() async {
            guard await turn.granted() else { return }
            defer { turn.signal() }
            guard !isOver, !Task.isCancelled else { return }
            await give()
        }

        func end(_ error: Base.Failure?) async {
            guard await turn.granted() else { return }
            defer { turn.signal() }
            guard !isOver, !Task.isCancelled else { return }
            if error == nil { await give() }
            held = nil
            isOver = true
            outlet.finish(error)
        }

        func awaited() async -> Timer.Instant? {
            guard await turn.granted() else { return nil }
            defer { turn.signal() }
            guard !isOver, held != nil, let deadline else {
                isTiming = false
                return nil
            }
            return deadline
        }

        func ring() async {
            guard await turn.granted() else { return }
            defer { turn.signal() }
            guard !isOver, !Task.isCancelled else { return }
            if isPast(deadline) { await give() }
        }

        private func give() async {
            guard let output = held.take() else { return }
            guard await outlet.room.granted() else { return }
            outlet.offer(.value(output))
        }

        private func isPast(_ deadline: Timer.Instant?) -> Bool {
            guard let limit, let deadline else { return false }
            return limit.isPast(deadline)
        }
    }

#endif
