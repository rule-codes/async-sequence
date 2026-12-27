#if !hasFeature(Embedded)

    public import Cardinal
    public import _Concurrency

    extension Async.Sequence {
        public struct Gather<Base: AsyncSequence & Sendable, Output: Sendable>: Sendable
        where Base.Element: Sendable {
            let start: @Sendable (Outlet<Output, Base.Failure>) -> Void
        }
    }

    extension Async.Sequence.Gather {
        package init<Timer: _Concurrency::Clock>(
            base: Base,
            limit: Async.Sequence.Limit<Timer>,
            add: @escaping @Sendable (inout Output?, Base.Element) async -> Bool
        ) {
            let round = Round(base: base, limit: limit, add: add)
            self.start = { outlet in round.start(into: outlet) }
        }

        package init<Timer: _Concurrency::Clock, Signal: AsyncSequence & Sendable>(
            base: Base,
            limit: Async.Sequence.Limit<Timer>?,
            until signal: Signal,
            add: @escaping @Sendable (inout Output?, Base.Element) async -> Bool
        ) where Signal.Failure == Base.Failure {
            let round = Round(base: base, limit: limit, add: add)
            self.start = { outlet in
                round.start(into: outlet) { tray in
                    outlet.hold(
                        Task {
                            if let error = await signal.drain({ _ in await tray.flush() }, ended: {}) { await tray.end(error) }
                            outlet.leave()
                        }
                    )
                }
            }
        }
    }

    extension Async.Sequence.Gather where Output == [Base.Element] {
        public init<Signal: AsyncSequence & Sendable>(
            base: Base,
            count: Cardinal? = nil,
            until signal: Signal
        ) where Signal.Failure == Base.Failure {
            self.init(
                base: base,
                limit: Async.Sequence.Limit<ContinuousClock>?.none,
                until: signal,
                add: Self.piece(of: count)
            )
        }

        package static func piece(
            of count: Cardinal?
        ) -> @Sendable (inout Output?, Base.Element) async -> Bool {
            let count = count.map { Int(clamping: $0) }
            return { piece, element in
                if piece == nil { piece = [element] } else { piece?.append(element) }
                guard let count, let piece else { return false }
                return piece.count >= count
            }
        }
    }

    extension Async.Sequence.Gather: AsyncSequence {
        public typealias Element = Output

        public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
            Async.Sequence.Sealed(Iterator(base: self))
        }
    }

#endif
