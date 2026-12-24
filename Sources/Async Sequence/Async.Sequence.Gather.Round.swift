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
            into outlet: Async.Sequence.Outlet<Output, Base.Failure>,
            signals: (@Sendable (Async.Sequence.Outlet<Gather.Arrival, Never>) async -> Base.Failure?)?
        ) async {
            let ends = Async.Channel<Async.Sequence.Signal<Gather.Arrival, Never>, Never>.unbounded()
            let arrivals = Async.Sequence.Outlet<Gather.Arrival, Never>(ends.sender)
            let receiver = ends.receiver.share()
            let arrival: @Sendable () async -> Gather.Step = {
                do throws(Async.Channel<Async.Sequence.Signal<Gather.Arrival, Never>, Never>.Interruption) {
                    return .arrived(try await receiver.next())
                } catch { return .arrived(nil) }
            }
            // SAFETY: the permit guards no state: it is the room for one output that the reader has not taken yet.
            let room = Async.Semaphore(capacity: .one)
            await withTaskGroup(of: Gather.Step.self) { group in
                group.addTask { [base] in
                    .ended(await arrivals.forward(base, at: Async.Semaphore(capacity: .one)) { .element($0) })
                }
                if let signals { group.addTask { .silent(await signals(arrivals)) } }
                group.addTask { await arrival() }
                var held: Output?
                var deadline: Instant?
                var isTiming = false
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
                        outlet.offer(.over(nil))
                        group.cancelAll()

                    case .silent(nil): continue

                    case .ended(let error), .silent(let error):
                        held = nil
                        outlet.offer(.over(error))
                        group.cancelAll()
                    }
                    if held != nil, !isTiming, let limit, let deadline {
                        isTiming = true
                        group.addTask { .woken(isDue: await limit.sleep(deadline)) }
                    }
                }
            }
        }

        func give(
            _ held: inout Output?,
            to outlet: Async.Sequence.Outlet<Output, Base.Failure>,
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
