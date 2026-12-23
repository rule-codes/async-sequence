public import _Concurrency

extension Async.Sequence.Failing {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.AsyncIterator

        @usableFromInline
        let transform: (Base.Failure) -> Failure

        @usableFromInline
        init(iterator: Base.AsyncIterator, transform: @escaping (Base.Failure) -> Failure) {
            self.iterator = iterator
            self.transform = transform
        }
    }
}

extension Async.Sequence.Failing.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Failure) -> Base.Element? {
        do throws(Base.Failure) {
            return try await iterator.next(isolation: actor)
        } catch {
            throw transform(error)
        }
    }
}
