public import _Concurrency

extension Async.Sequence.Map {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.AsyncIterator

        @usableFromInline
        let transform: Async.Sequence.Transform<Base.Element, Output, Base.Failure>

        @usableFromInline
        init(iterator: Base.AsyncIterator, transform: Async.Sequence.Transform<Base.Element, Output, Base.Failure>) {
            self.iterator = iterator
            self.transform = transform
        }
    }
}

extension Async.Sequence.Map.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Base.Failure) -> Output? {
        guard let element = try await iterator.next(isolation: actor) else { return nil }
        return try await transform(element)
    }
}
