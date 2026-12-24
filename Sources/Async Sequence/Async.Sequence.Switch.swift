#if !hasFeature(Embedded)

    import Async_Channel
    import Async_Semaphore
    public import _Concurrency

    extension Async.Sequence {
        public struct Switch<Base: AsyncSequence & Sendable, Segment: AsyncSequence & Sendable>: Sendable
        where Segment.Element: Sendable, Segment.Failure == Base.Failure {
            let base: Base
            let transform: @Sendable (Base.Element) async -> Segment

            public init(base: Base, transform: @escaping @Sendable (Base.Element) async -> Segment) {
                self.base = base
                self.transform = transform
            }
        }
    }

    extension Async.Sequence.Switch: AsyncSequence {
        public typealias Element = Segment.Element

        public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
            Async.Sequence.Sealed(Iterator(base: self))
        }
    }

    extension Async.Sequence.Switch {
        func run(
            into outlet: Async.Sequence.Outlet<Segment.Element, Base.Failure>
        ) async {
            let ends = Async.Channel<Async.Sequence.Signal<Segment, Never>, Never>.unbounded()
            let segments = Async.Sequence.Outlet<Segment, Never>(ends.sender)
            let arrivals = ends.receiver.share()
            let arrival: @Sendable () async -> Step = {
                do throws(Async.Channel<Async.Sequence.Signal<Segment, Never>, Never>.Interruption) {
                    return .arrived(try await arrivals.next())
                } catch { return .arrived(nil) }
            }
            await withTaskGroup(of: Step.self) { group in
                group.addTask { [base, transform] in
                    .ended(await segments.forward(base, at: Async.Semaphore(capacity: .one), transform))
                }
                group.addTask { await arrival() }
                var newest: Turn?
                var isEnded = false
                for await step in group {
                    switch step {
                    case .arrived(.value(let segment, let demand)):
                        newest?.end()
                        let turn = Turn(segment, into: outlet)
                        newest = turn
                        group.addTask { .settled(turn, await turn.settled()) }
                        group.addTask { await arrival() }
                        demand.signal()

                    case .arrived: continue

                    case .ended(let error?), .settled(_, let error?):
                        outlet.offer(.over(error))
                        group.cancelAll()

                    case .ended(nil): isEnded = true

                    case .settled(let turn, nil):
                        if turn.demand === newest?.demand { newest = nil }
                    }
                    if isEnded, newest == nil { outlet.offer(.over(nil)) }
                }
            }
        }
    }

#endif
