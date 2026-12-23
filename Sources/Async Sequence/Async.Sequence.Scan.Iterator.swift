public import _Concurrency

extension Async.Sequence.Scan {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.AsyncIterator

        @usableFromInline
        var start: Async.Sequence.Scan<Base, Output>.Start

        @usableFromInline
        let combine: Async.Sequence.Combination<Output, Base.Element, Output, Base.Failure>

        @usableFromInline
        init(iterator: Base.AsyncIterator, start: Async.Sequence.Scan<Base, Output>.Start, combine: Async.Sequence.Combination<Output, Base.Element, Output, Base.Failure>) {
            self.iterator = iterator
            self.start = start
            self.combine = combine
        }
    }
}

extension Async.Sequence.Scan.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Base.Failure) -> Output? {
        guard let element = try await iterator.next(isolation: actor) else { return nil }
        let output: Output
        switch start {
        case .value(let value): output = try await combine(value, element)
        case .element(let first): output = first(element)
        }
        start = .value(output)
        return output
    }
}
