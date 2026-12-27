#if !hasFeature(Embedded)

    public import _Concurrency

    extension Async.Sequence.Combine {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let bases: (repeat Async.Sequence.Source<each Base, Failure>)
            var cells: (repeat Async.Sequence.Newest<(each Base).Element>)?
            var feed: Async.Sequence.Feed<Void, Failure>?
            var taken: Async.Sequence.Demand?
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
            do throws(Failure) {
                if let element = try await pull(isolation: actor) { return element }
            } catch {
                stop()
                throw error
            }
            stop()
            return nil
        }

        private mutating func stop() {
            isOver = true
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
            for _ in repeat each cells { count += 1 }
            let isFirst = self.feed == nil
            let feed = self.feed ?? Async.Sequence.Feed(joining: repeat each bases, into: repeat each cells, expecting: count)
            self.feed = feed
            while true {
                taken?.permit.signal()
                taken = nil
                switch try await feed.next() {
                case .value(_, let demand):
                    taken = demand
                    var isChanged = false
                    for cell in repeat each cells {
                        if isFirst || cell === demand, cell.advance() { isChanged = true }
                    }
                    guard isChanged else { continue }
                    do throws(Async.Sequence.Missing) { return (repeat try (each cells).current()) } catch {}

                case .end(let demand):
                    var isPossible = true
                    for cell in repeat each cells {
                        if cell === demand, cell.isEmpty { isPossible = false }
                    }
                    if !isPossible { return nil }

                case .over, nil: return nil
                }
            }
        }
    }

#endif
