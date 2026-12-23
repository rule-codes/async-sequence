#if !hasFeature(Embedded)

    import Async_Publication
    import Async_Semaphore
    public import _Concurrency

    extension Async.Sequence.Zip {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let bases: (repeat Async.Sequence.Source<each Base, Failure>)
            let cells: (repeat Async.Sequence.Newest<(each Base).Element>)
            var feed: Async.Sequence.Feed<Void, Failure>?
            var started = false

            init(bases: (repeat Async.Sequence.Source<each Base, Failure>)) {
                self.bases = bases
                self.cells = (repeat Async.Sequence.Newest(for: each bases))
            }
        }
    }

    extension Async.Sequence.Zip.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(Failure) -> (repeat (each Base).Element)? {
            let feed = self.feed ?? Async.Sequence.Feed(joining: repeat each bases, into: repeat each cells)
            self.feed = feed
            for cell in repeat each cells {
                if started { cell.demand.signal() }
            }
            started = true
            for _ in repeat each cells {
                guard let signal = try await feed.next() else { return nil }
                guard case .value = signal else {
                    try await feed.end()
                    return nil
                }
            }
            for cell in repeat each cells { cell.advance() }
            do throws(Async.Sequence.Missing) { return (repeat try (each cells).current()) } catch { return nil }
        }
    }

#endif
