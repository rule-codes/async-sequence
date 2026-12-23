public import _Concurrency

extension Async.Sequence.Filter {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.AsyncIterator

        @usableFromInline
        let predicate: Async.Sequence.Predicate<Base.Element, Base.Failure>

        @usableFromInline
        init(iterator: Base.AsyncIterator, predicate: Async.Sequence.Predicate<Base.Element, Base.Failure>) {
            self.iterator = iterator
            self.predicate = predicate
        }
    }
}

extension Async.Sequence.Filter.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Base.Failure) -> Base.Element? {
        while let element = try await iterator.next(isolation: actor) {
            if try await predicate(element) { return element }
        }
        return nil
    }
}
