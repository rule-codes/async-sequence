#if !hasFeature(Embedded)

    public import _Concurrency

    extension Async.Sequence.Combine {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let bases: (repeat Async.Sequence.Source<each Base, Failure>)
            var cells: (repeat Async.Sequence.Newest<(each Base).Element>)?
            var feed: Async.Sequence.Feed<Void, Failure>?
            var taken: (any Async.Sequence.Demand)?
            var isOver = false

            init(bases: (repeat Async.Sequence.Source<each Base, Failure>)) {
                self.bases = bases
            }
        }
    }

    extension Async.Sequence.Combine.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async throws(Failure) -> (repeat (each Base).Element)? {
            guard !isOver else { return nil }
            isOver = true
            defer { if isOver { stop() } }
            guard let element = try await pull(isolation: actor) else { return nil }
            isOver = false
            return element
        }

        private mutating func stop() {
            cells = nil
            feed = nil
            taken = nil
        }

        @inline(__always)
        private mutating func pull(
            isolation actor: isolated (any Actor)?
        ) async throws(Failure) -> (repeat (each Base).Element)? {
            let cells = self.cells ?? (repeat Async.Sequence.Newest(for: each bases))
            self.cells = cells
            var count = 0
            repeat (each cells).tally(&count)
            let isFirst = self.feed == nil
            let feed = self.feed ?? Async.Sequence.Feed(joining: repeat each bases, into: repeat each cells, expecting: count)
            self.feed = feed
            while true {
                taken?.signal()
                taken = nil
                let signal = try await feed.next()
                do throws(Async.Sequence.Missing) {
                    switch signal {
                    case .value(_, let demand):
                        taken = demand
                        var isChanged = false
                        repeat (each cells).advance(if: isFirst || demand === (each cells), &isChanged)
                        if isChanged { return (repeat try (each cells).current()) }

                    case .end(let demand): repeat try (each cells).end(if: demand === (each cells))

                    case .over, nil: return nil
                    }
                } catch { return nil }
            }
        }
    }

#endif
