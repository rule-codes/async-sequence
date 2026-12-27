#if !hasFeature(Embedded)

    public import _Concurrency

    extension Async.Sequence.Merge {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let base: Async.Sequence.Merge<Element, Failure>
            var feed: Async.Sequence.Feed<Element, Failure>?
            var taken: Async.Sequence.Demand?
            var isOver = false

            init(base: Async.Sequence.Merge<Element, Failure>) {
                self.base = base
            }
        }
    }

    extension Async.Sequence.Merge.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(Failure) -> Element? {
            guard !isOver else { return nil }
            let feed = self.feed ?? Async.Sequence.Feed(base.start)
            self.feed = feed
            taken?.permit.signal()
            taken = nil
            isOver = true
            defer { if isOver { self.feed = nil } }
            while let signal = try await feed.next() {
                guard case .value(let element, let demand) = signal else { continue }
                taken = demand
                isOver = false
                return element
            }
            return nil
        }
    }

#endif
