#if !hasFeature(Embedded)

    public import _Concurrency

    extension Async.Sequence.Buffer {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            var feed: Async.Sequence.Feed<Base.Element, Base.Failure>?
        }
    }

    extension Async.Sequence.Buffer.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(Base.Failure) -> Base.Element? {
            guard let feed = feed.take() else { return nil }
            while let signal = try await feed.next() {
                guard case .value(let element, _) = signal else { continue }
                feed.outlet.room.signal()
                self.feed = feed
                return element
            }
            return nil
        }
    }

#endif
