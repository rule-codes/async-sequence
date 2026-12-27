#if !hasFeature(Embedded)

    import Async_Publication
    public import _Concurrency

    extension Async.Sequence.Latest {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let base: Async.Sequence.Latest<Base, Other>
            var newest: Async.Sequence.Newest<Other.Element>?
            var feed: Async.Sequence.Feed<Base.Element, Base.Failure>?
            var taken: Async.Sequence.Demand?

            init(base: Async.Sequence.Latest<Base, Other>) {
                self.base = base
            }
        }
    }

    extension Async.Sequence.Latest.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(Base.Failure) -> (Base.Element, Other.Element)? {
            let newest = self.newest ?? Async.Sequence.Newest<Other.Element>()
            self.newest = newest
            let feed = self.feed ?? base.start(newest.demand, newest.arrival)
            self.feed = feed
            while true {
                taken?.signal()
                taken = nil
                let signal = try await feed.next()
                newest.advance()
                switch signal {
                case .value(let element, let demand):
                    taken = demand
                    if let value = newest.value { return (element, value) }

                case .end(let demand):
                    if demand === newest.demand, newest.value != nil { continue }
                    return nil

                case .over, nil: return nil
                }
            }
        }
    }

#endif
