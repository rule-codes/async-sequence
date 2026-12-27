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

            private var held: Output?
            private var deadline: Timer.Instant?
            private var isTiming = false
            private var isOver = false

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

    // SAFETY: the variables are private, and each method that reaches them holds the one permit of `turn` while it does, so one call at a time reaches the variables.
    extension Async.Sequence.Gather.Tray: @unchecked Sendable where Timer: Sendable {}

    extension Async.Sequence.Gather.Tray {
        func take(_ element: Base.Element) async {
            if await turn.granted() {
                defer { turn.signal() }
                if !isOver, !Task.isCancelled {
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
            }
        }

        func flush() async {
            if await turn.granted() {
                defer { turn.signal() }
                if !isOver, !Task.isCancelled { await give() }
            }
        }

        func end(_ error: Base.Failure?) async {
            if await turn.granted() {
                defer { turn.signal() }
                if !isOver, !Task.isCancelled {
                    if error == nil { await give() }
                    held = nil
                    isOver = true
                    outlet.finish(error)
                }
            }
        }

        func awaited() async -> Timer.Instant? {
            var awaited: Timer.Instant?
            if await turn.granted() {
                defer { turn.signal() }
                if held != nil { awaited = deadline }
                isTiming = awaited != nil
            }
            return awaited
        }

        func ring() async {
            if await turn.granted() {
                defer { turn.signal() }
                if !isOver, !Task.isCancelled, isPast(deadline) { await give() }
            }
        }

        private func give() async {
            if let output = held.take(), await outlet.room.granted() { outlet.offer(.value(output)) }
        }

        private func isPast(_ deadline: Timer.Instant?) -> Bool {
            guard let limit, let deadline else { return false }
            return limit.isPast(deadline)
        }
    }

#endif
