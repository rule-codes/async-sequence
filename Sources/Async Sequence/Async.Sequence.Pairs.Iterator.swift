public import _Concurrency

extension Async.Sequence.Pairs {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.AsyncIterator

        @usableFromInline
        var previous: Base.Element?

        @usableFromInline
        init(iterator: Base.AsyncIterator) {
            self.iterator = iterator
            self.previous = nil
        }
    }
}

extension Async.Sequence.Pairs.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Base.Failure) -> (Base.Element, Base.Element)? {
        while let element = try await iterator.next(isolation: actor) {
            defer { previous = element }
            if let previous { return (previous, element) }
        }
        return nil
    }
}
