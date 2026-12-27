public import _Concurrency

extension Async.Sequence.Join {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.AsyncIterator?

        @usableFromInline
        var segment: Base.Element.AsyncIterator?

        @inlinable
        init(iterator: Base.AsyncIterator) {
            self.iterator = iterator
            self.segment = nil
        }
    }
}

extension Async.Sequence.Join.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Base.Failure) -> Base.Element.Element? {
        do throws(Base.Failure) {
            while true {
                if let element = try await segment?.next(isolation: actor) { return element }
                segment = nil
                guard let next = try await iterator?.next(isolation: actor) else { break }
                segment = next.makeAsyncIterator()
            }
        } catch {
            iterator = nil
            segment = nil
            throw error
        }
        iterator = nil
        return nil
    }
}
