public import _Concurrency

extension Async.Sequence.Concatenation {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var first: First.AsyncIterator?

        @usableFromInline
        var second: Second.AsyncIterator

        @usableFromInline
        init(first: First.AsyncIterator?, second: Second.AsyncIterator) {
            self.first = first
            self.second = second
        }
    }
}

extension Async.Sequence.Concatenation.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(First.Failure) -> First.Element? {
        if let element = try await first?.next(isolation: actor) { return element }
        first = nil
        return try await second.next(isolation: actor)
    }
}
