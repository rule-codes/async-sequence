#if !hasFeature(Embedded)

    public import _Concurrency

    extension Async.Sequence {
        public struct Switch<Base: AsyncSequence & Sendable, Segment: AsyncSequence & Sendable>: Sendable
        where Segment.Element: Sendable, Segment.Failure == Base.Failure {
            let base: Base
            let transform: Choice

            public init(base: Base, transform: @escaping @Sendable (Base.Element) -> Segment) {
                self.base = base
                self.transform = .sync(transform)
            }

            public init(base: Base, transform: @escaping @Sendable (Base.Element) async -> Segment) {
                self.base = base
                self.transform = .async(transform)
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
            let steps = Async.Sequence.Outlet<Step, Never>()
            steps.hold(
                Task { [base, transform] in
                    let demand = Async.Sequence.Demand()
                    guard let error = await steps.forward(base, at: demand, { .arrived(await transform($0)) }) else { return }
                    steps.offer(.value(.failed(error), demand))
                }
            )
            var newest: Turn?
            defer {
                newest?.end()
                steps.close()
            }
            var isEnded = false
            while let signal = await steps.next() {
                switch signal {
                case .value(.arrived(let segment), let demand):
                    newest?.end()
                    newest = Turn(segment, into: outlet, reporting: steps)
                    demand?.permit.signal()

                case .value(.failed(let error), _), .value(.settled(let error?), _): return outlet.finish(error)

                case .value(.settled(nil), let demand):
                    if demand === newest?.demand { newest = nil }

                case .end: isEnded = true

                case .over: return
                }
                if isEnded, newest == nil { return outlet.finish(nil) }
            }
        }
    }

#endif
