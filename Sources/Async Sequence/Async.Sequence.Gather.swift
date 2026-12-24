#if !hasFeature(Embedded)

    import Async_Semaphore
    package import Cardinal
    public import _Concurrency

    extension Async.Sequence {
        public struct Gather<Base: AsyncSequence & Sendable, Output: Sendable>: Sendable
        where Base.Element: Sendable {
            let run: @Sendable (Outlet<Output>) async -> Fault<Base.Failure>?
        }
    }

    extension Async.Sequence.Gather {
        package init<Instant: InstantProtocol>(
            base: Base,
            limit: Async.Sequence.Limit<Instant>,
            add: @escaping @Sendable (inout Output?, Base.Element) async -> Bool
        ) {
            let round = Round(base: base, limit: limit, add: add)
            self.run = { outlet in await round.run(into: outlet, signals: nil) }
        }

        package init<Instant: InstantProtocol, Signal: AsyncSequence & Sendable>(
            base: Base,
            limit: Async.Sequence.Limit<Instant>?,
            until signal: Signal,
            add: @escaping @Sendable (inout Output?, Base.Element) async -> Bool
        ) where Signal.Failure == Base.Failure {
            let round = Round(base: base, limit: limit, add: add)
            self.run = { outlet in
                await round.run(into: outlet) { arrivals in
                    await arrivals.forward(signal, at: Async.Semaphore(capacity: .one)) { _ in .signal }
                }
            }
        }
    }

    extension Async.Sequence.Gather where Output == [Base.Element] {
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
