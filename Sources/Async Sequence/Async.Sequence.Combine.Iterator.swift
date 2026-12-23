#if !hasFeature(Embedded)

    import Async_Publication
    import Async_Semaphore
    public import _Concurrency

    extension Async.Sequence.Combine {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let bases: (repeat Async.Sequence.Source<each Base, Failure>)
            let cells: (repeat Async.Sequence.Newest<(each Base).Element>)
            var feed: Async.Sequence.Feed<Void, Failure>?
            var taken: Async.Semaphore?

            init(bases: (repeat Async.Sequence.Source<each Base, Failure>)) {
                self.bases = bases
                self.cells = (repeat Async.Sequence.Newest(for: each bases))
            }
        }
    }

    extension Async.Sequence.Combine.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(Failure) -> (repeat (each Base).Element)? {
            let feed = self.feed ?? Async.Sequence.Feed(joining: repeat each bases, into: repeat each cells)
            self.feed = feed
            while true {
                taken?.signal()
                taken = nil
                switch try await feed.next() {
                case .value(_, let demand):
                    taken = demand
                    for cell in repeat each cells {
                        if cell.demand === demand { cell.advance() }
                    }
                    do throws(Async.Sequence.Missing) { return (repeat try (each cells).current()) } catch {}

                case .end(let demand):
                    var isPossible = true
                    for cell in repeat each cells {
                        if cell.demand === demand, cell.value == nil { isPossible = false }
                    }
                    if !isPossible {
                        try await feed.end()
                        return nil
                    }

                case nil: return nil
                }
            }
        }
    }

#endif
