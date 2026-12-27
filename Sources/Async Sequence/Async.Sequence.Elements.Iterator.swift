public import _Concurrency

extension Async.Sequence.Elements {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.Iterator

        @usableFromInline
        var isOver: Bool

        @inlinable
        init(iterator: Base.Iterator) {
            self.iterator = iterator
            self.isOver = false
        }
    }
}

extension Async.Sequence.Elements.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Never) -> Base.Element? {
        if !isOver, !Task.isCancelled, let element = iterator.next() { return element }
        isOver = true
        return nil
    }
}
