public import _Concurrency

extension Async.Sequence.Distinct.Consecutive {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.AsyncIterator

        @usableFromInline
        let areEqual: Async.Sequence.Comparison<Base.Element, Base.Failure>

        @usableFromInline
        var previous: Base.Element?

        @usableFromInline
        init(iterator: Base.AsyncIterator, areEqual: Async.Sequence.Comparison<Base.Element, Base.Failure>) {
            self.iterator = iterator
            self.areEqual = areEqual
            self.previous = nil
        }
    }
}

extension Async.Sequence.Distinct.Consecutive.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Base.Failure) -> Base.Element? {
        while let element = try await iterator.next(isolation: actor) {
            if let previous, try await areEqual(previous, element) { continue }
            previous = element
            return element
        }
        return nil
    }
}
