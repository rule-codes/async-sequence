public import _Concurrency

extension Async.Sequence.Compact {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.AsyncIterator

        @usableFromInline
        init(iterator: Base.AsyncIterator) {
            self.iterator = iterator
        }
    }
}

extension Async.Sequence.Compact.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Base.Failure) -> Wrapped? {
        while let element = try await iterator.next(isolation: actor) {
            if let element { return element }
        }
        return nil
    }
}
