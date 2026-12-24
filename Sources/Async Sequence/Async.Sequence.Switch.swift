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
            into outlet: Async.Sequence.Outlet<Segment.Element>
        ) async -> Async.Sequence.Fault<Base.Failure>? {
            let ends = Async.Channel<Async.Sequence.Signal<Segment>?, Never>.unbounded()
            let segments = Async.Sequence.Outlet<Segment>(ends.sender)
            let arrivals = ends.receiver.share()
            let arrival: @Sendable () async -> Step = {
                do throws(Async.Channel<Async.Sequence.Signal<Segment>?, Never>.Interruption) {
                    guard let signal = try await arrivals.next() else { return .arrived(nil) }
                    return .arrived(signal)
                } catch { return .arrived(nil) }
            }
            return await withTaskGroup(of: Step.self) { group in
                group.addTask { [base, transform] in
                    .settled(await segments.forward(base, at: Async.Semaphore(capacity: .one), transform))
                }
                group.addTask { await arrival() }
                var newest: Turn?
                var first: Async.Sequence.Fault<Base.Failure>?
                for await step in group {
                    switch step {
                    case .arrived(.value(let segment, let demand)):
                        newest?.end()
                        let turn = Turn(segment, into: outlet)
                        newest = turn
                        group.addTask { .settled(await turn.settled()) }
                        group.addTask { await arrival() }
                        demand.signal()

                    case .arrived: continue

                    case .settled(let fault):
                        guard let fault else { continue }
                        group.cancelAll()
                        first = fault.preferred(over: first)
                    }
                }
                return first
            }
        }
    }

#endif
