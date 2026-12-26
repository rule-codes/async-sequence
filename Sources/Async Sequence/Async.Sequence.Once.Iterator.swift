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

extension Async.Sequence.Once.Iterator: Swift.Sendable where Element: Swift.Sendable, Failure: Swift.Sendable {}
extension Async.Sequence.Once.Iterator: Swift.Equatable where Element: Swift.Equatable, Failure: Swift.Equatable {}
extension Async.Sequence.Once.Iterator: Swift.Hashable where Element: Swift.Hashable, Failure: Swift.Hashable {}
