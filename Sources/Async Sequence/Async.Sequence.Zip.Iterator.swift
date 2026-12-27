#if !hasFeature(Embedded)

    public import _Concurrency

    extension Async.Sequence.Zip {
        // swift-linter:disable:next domain nesting depth
        // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let bases: (repeat Async.Sequence.Source<each Base, Failure>)
            var cells: (repeat Async.Sequence.Newest<(each Base).Element>)?
            var feed: Async.Sequence.Feed<Void, Failure>?
            var started = false
            var isOver = false

            init(bases: (repeat Async.Sequence.Source<each Base, Failure>)) {
                self.bases = bases
            }
        }
    }

    extension Async.Sequence.Zip.Iterator: AsyncIteratorProtocol {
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
        }

        @inline(__always)
        private mutating func pull(
            isolation actor: isolated (any Actor)?
        ) async throws(Failure) -> (repeat (each Base).Element)? {
            let cells = self.cells ?? (repeat Async.Sequence.Newest(for: each bases))
            self.cells = cells
            let feed = self.feed ?? Async.Sequence.Feed(joining: repeat each bases, into: repeat each cells)
            self.feed = feed
            for cell in repeat each cells {
                if started { cell.permit.signal() }
            }
            started = true
            for _ in repeat each cells {
                guard case .value = try await feed.next() else { return nil }
            }
            for cell in repeat each cells { cell.advance() }
            do throws(Async.Sequence.Missing) { return (repeat try (each cells).current()) } catch { return nil }
        }
    }

#endif
