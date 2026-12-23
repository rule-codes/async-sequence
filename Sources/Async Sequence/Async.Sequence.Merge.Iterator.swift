#if !hasFeature(Embedded)

    import Async_Semaphore
    public import _Concurrency

    extension Async.Sequence.Merge {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let base: Async.Sequence.Merge<First, Second>
            var feed: Async.Sequence.Feed<First.Element, First.Failure>?
            var taken: Async.Semaphore?

            init(base: Async.Sequence.Merge<First, Second>) {
                self.base = base
            }
        }
    }

    extension Async.Sequence.Merge.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(First.Failure) -> First.Element? {
            let feed = self.feed ?? base.start()
            self.feed = feed
            taken?.signal()
            taken = nil
            while let signal = try await feed.next() {
                guard case .value(let element, let demand) = signal else { continue }
                taken = demand
                return element
            }
            return nil
        }
    }

#endif
