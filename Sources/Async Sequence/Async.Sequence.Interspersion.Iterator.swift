public import _Concurrency

extension Async.Sequence.Interspersion {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.AsyncIterator

        @usableFromInline
        let separator: Separator

        @usableFromInline
        var between: Separator.AsyncIterator?

        @usableFromInline
        var pending: Base.Element?

        @usableFromInline
        var started: Bool

        @usableFromInline
        init(iterator: Base.AsyncIterator, separator: Separator) {
            self.iterator = iterator
            self.separator = separator
            self.between = nil
            self.pending = nil
            self.started = false
        }
    }
}

extension Async.Sequence.Interspersion.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Base.Failure) -> Base.Element? {
        if !started {
            started = true
            return try await iterator.next(isolation: actor)
        }
        if pending == nil {
            guard let element = try await iterator.next(isolation: actor) else { return nil }
            pending = element
            between = separator.makeAsyncIterator()
        }
        if let element = try await between?.next(isolation: actor) { return element }
        between = nil
        defer { pending = nil }
        return pending
    }
}
