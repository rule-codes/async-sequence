#if !hasFeature(Embedded)

    import Async_Channel
    import Async_Semaphore
    import _Concurrency

    extension Async.Sequence.Gather {
        struct Round<Instant: InstantProtocol>: Sendable {
            let base: Base
            let limit: Async.Sequence.Limit<Instant>?
            let add: @Sendable (inout Output?, Base.Element) async -> Bool
        }
    }

    extension Async.Sequence.Gather.Round {
        typealias Gather = Async.Sequence.Gather<Base, Output>

        func run(
            into outlet: Async.Sequence.Outlet<Output>,
            signals: (@Sendable (Async.Sequence.Outlet<Gather.Arrival>) async -> Async.Sequence.Fault<Base.Failure>?)?
        ) async -> Async.Sequence.Fault<Base.Failure>? {
            let ends = Async.Channel<Async.Sequence.Signal<Gather.Arrival>?, Never>.unbounded()
            let arrivals = Async.Sequence.Outlet<Gather.Arrival>(ends.sender)
            let receiver = ends.receiver.share()
            let arrival: @Sendable () async -> Gather.Step = {
                do throws(Async.Channel<Async.Sequence.Signal<Gather.Arrival>?, Never>.Interruption) {
                    guard let signal = try await receiver.next() else { return .arrived(nil) }
                    return .arrived(signal)
                } catch { return .arrived(nil) }
            }
            // SAFETY: the permit guards no state: it is the room for one output that the reader has not taken yet.
            let room = Async.Semaphore(capacity: .one)
            return await withTaskGroup(of: Gather.Step.self) { group in
                group.addTask { [base] in
                    .ended(await arrivals.forward(base, at: Async.Semaphore(capacity: .one)) { .element($0) })
                }
                if let signals { group.addTask { .silent(await signals(arrivals)) } }
                group.addTask { await arrival() }
                var held: Output?
                var deadline: Instant?
                var isTiming = false
                var isOver = false
                var first: Async.Sequence.Fault<Base.Failure>?
                for await step in group {
                    switch step {
                    case .arrived(.value(.signal, let demand)) where !group.isCancelled:
                        await give(&held, to: outlet, in: room)
                        demand.signal()
                        group.addTask { await arrival() }

                    case .arrived(.value(.element(let element), let demand)) where !group.isCancelled:
                        if isPast(deadline) { await give(&held, to: outlet, in: room) }
                        if limit?.measure != .rest || deadline == nil || isPast(deadline) {
                            let isNew = held == nil
                            let isFull = await add(&held, element)
                            if isNew || limit?.measure == .pause { deadline = end() }
                            if isFull { await give(&held, to: outlet, in: room) }
                        }
                        demand.signal()
                        group.addTask { await arrival() }

                    case .arrived(.end) where !group.isCancelled: group.addTask { await arrival() }

                    case .arrived: continue

                    case .woken(let isDue):
                        guard isDue else { continue }
                        isTiming = false
                        if isPast(deadline) { await give(&held, to: outlet, in: room) }

                    case .ended(nil):
                        await give(&held, to: outlet, in: room)
                        isOver = !Task.isCancelled
                        group.cancelAll()

                    case .ended(let fault), .silent(let fault):
                        guard let fault, !isOver else { continue }
                        group.cancelAll()
                        held = nil
                        first = fault.preferred(over: first)
                    }
                    if held != nil, !isTiming, let limit, let deadline {
                        isTiming = true
                        group.addTask { .woken(isDue: await limit.sleep(deadline)) }
                    }
                }
                return first
            }
        }

        func give(
            _ held: inout Output?,
            to outlet: Async.Sequence.Outlet<Output>,
            in room: Async.Semaphore
        ) async {
            guard let output = held.take() else { return }
            do throws(Async.Semaphore.Error) { try await room.wait() } catch { return }
            outlet.offer(.value(output, room))
        }

        func isPast(_ deadline: Instant?) -> Bool {
            guard let limit, let deadline else { return false }
            return deadline <= limit.now()
        }

        func end() -> Instant? {
            limit.map { $0.now().advanced(by: $0.duration) }
        }
    }

#endif
