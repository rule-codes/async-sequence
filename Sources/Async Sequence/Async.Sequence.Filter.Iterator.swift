public import _Concurrency

extension Async.Sequence.Filter {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var baseIterator: Base.AsyncIterator

        @usableFromInline
        var finished: Bool

        @usableFromInline
        let predicate: Async.Sequence.Transform<Base.Element, Bool>

        @usableFromInline
        init(
            baseIterator: Base.AsyncIterator,
            predicate: Async.Sequence.Transform<Base.Element, Bool>
        ) {
            self.baseIterator = baseIterator
            self.finished = false
            self.predicate = predicate
        }
    }
}

extension Async.Sequence.Filter.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async -> Base.Element? {
        guard !finished else { return nil }
        while true {
            let element: Base.Element?
            do throws(Base.Failure) {
                element = try await baseIterator.next(isolation: actor)
            } catch {
                finished = true
                return nil
            }
            guard let element else {
                finished = true
                return nil
            }
            let included: Bool
            switch predicate {
            case .sync(let f): included = f(element)
            case .async(let f): included = await f(element)
            }
            if included {
                return element
            }
        }
    }
}
