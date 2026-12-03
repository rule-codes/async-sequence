public import _Concurrency

extension Async.Sequence.FlatMap {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var baseIterator: Base.AsyncIterator

        /// Set once `next` has returned `nil`, so every later call returns `nil`
        /// without pulling from the base again.
        @usableFromInline
        var finished: Bool

        @usableFromInline
        let transform: Async.Sequence.Transform<Base.Element, Segment>

        /// The segment being read, until it ends or throws.
        @usableFromInline
        var currentIterator: Segment.AsyncIterator?

        @usableFromInline
        init(
            baseIterator: Base.AsyncIterator,
            transform: Async.Sequence.Transform<Base.Element, Segment>
        ) {
            self.baseIterator = baseIterator
            self.finished = false
            self.transform = transform
            self.currentIterator = nil
        }
    }
}

extension Async.Sequence.FlatMap.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        // swift-linter:disable:next existential parameter
        // REASON: AsyncIteratorProtocol's `next(isolation:)` takes the caller's actor as `isolated (any Actor)?`; this is how the closures run in the caller's isolation.
        // swiftlint:disable:next no_any_protocol_existential
        isolation actor: isolated (any Actor)? = #isolation
    ) async -> Segment.Element? {
        guard !finished else { return nil }
        while true {
            if var inner = currentIterator {
                let element: Segment.Element?
                do throws(Segment.Failure) {
                    element = try await inner.next(isolation: actor)
                } catch {
                    element = nil
                }
                if let element {
                    currentIterator = inner
                    return element
                }
                currentIterator = nil
            }

            let base: Base.Element?
            do throws(Base.Failure) {
                base = try await baseIterator.next(isolation: actor)
            } catch {
                finished = true
                return nil
            }
            guard let base else {
                finished = true
                return nil
            }

            let segment: Segment
            switch transform {
            case .sync(let f): segment = f(base)
            case .async(let f): segment = await f(base)
            }
            currentIterator = segment.makeAsyncIterator()
        }
    }
}
