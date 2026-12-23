public import _Concurrency

extension Async.Sequence.Once {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var element: Element?

        @usableFromInline
        init(element: Element?) {
            self.element = element
        }
    }
}

extension Async.Sequence.Once.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Failure) -> Element? {
        defer { element = nil }
        return element
    }
}
