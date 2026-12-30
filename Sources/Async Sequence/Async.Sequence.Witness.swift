public import _Concurrency

extension Async.Sequence {
    public struct Witness<Element, Failure: Swift.Error>: Swift.Sendable {
        @usableFromInline
        let start: @Sendable () -> Iterator

        @inlinable
        public init(_ start: @escaping @Sendable () -> Iterator) {
            self.start = start
        }
    }
}

extension Async.Sequence.Witness {
    @inlinable
    public init<Source: AsyncSequence & Sendable>(
        _ source: Source,
        transform: @escaping @Sendable (Source.Failure) -> Failure
    ) where Source.Element == Element {
        self.init {
            var iterator = Async.Sequence.Failing(base: source, transform: transform).makeAsyncIterator()
            return Iterator { () async throws(Failure) -> Element? in
                try await iterator.next(isolation: #isolation)
            }
        }
    }
}

extension Async.Sequence.Witness where Element: Swift.Sendable {
    @inlinable
    public init(_ elements: [Element]) {
        self.init {
            var rest = elements[...]
            return Iterator { () async throws(Failure) -> Element? in rest.popFirst() }
        }
    }
}

extension Async.Sequence.Witness: AsyncSequence {
    @inlinable
    public func makeAsyncIterator() -> Iterator { start() }
}
