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
            let ends = Async.Channel<Async.Sequence.Signal<Step, Never>, Never>.unbounded()
            let steps = Async.Sequence.Outlet<Step, Never>(ends.sender)
            let receiver = ends.receiver.share()
            await withTaskGroup(of: Void.self) { group in
                group.addTask { [base, transform] in
                    let demand = Async.Semaphore(capacity: .one)
                    guard let error = await steps.forward(base, at: demand, { .arrived(await transform($0)) }) else { return }
                    steps.offer(.value(.failed(error), demand))
                }
                var newest: Turn?
                defer {
                    newest?.end()
                    group.cancelAll()
                }
                var isEnded = false
                while true {
                    let signal: Async.Sequence.Signal<Step, Never>?
                    do throws(Async.Channel<Async.Sequence.Signal<Step, Never>, Never>.Interruption) {
                        signal = try await receiver.next()
                    } catch { return }
                    switch signal {
                    case .value(.arrived(let segment), let demand):
                        newest?.end()
                        newest = Turn(segment, into: outlet, reporting: steps)
                        demand.signal()

                    case .value(.failed(let error), _), .value(.settled(let error?), _):
                        outlet.offer(.over(error))
                        return

                    case .value(.settled(nil), let demand):
                        if demand === newest?.demand { newest = nil }

                    case .end: isEnded = true

                    case .over, nil: return
                    }
                    if isEnded, newest == nil { outlet.offer(.over(nil)) }
                }
            }
        }
    }

#endif
