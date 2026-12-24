#if !hasFeature(Embedded)

    import Async_Semaphore
    public import _Concurrency

    extension Async.Sequence.Gather {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let base: Async.Sequence.Gather<Base, Output>
            var feed: Async.Sequence.Feed<Output, Base.Failure>?

            init(base: Async.Sequence.Gather<Base, Output>) {
                self.base = base
            }
        }
    }

    extension Async.Sequence.Gather.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(Base.Failure) -> Output? {
            let feed = self.feed ?? Async.Sequence.Feed(base.run)
            self.feed = feed
            while let signal = try await feed.next() {
                guard case .value(let output, let room) = signal else { continue }
                room.signal()
                return output
            }
            return nil
        }
    }

#endif
