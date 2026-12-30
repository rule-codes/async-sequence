public import _Concurrency

extension Async.Sequence {
    public struct Concatenation<First: AsyncSequence, Second: AsyncSequence>
    where First.Element == Second.Element, First.Failure == Second.Failure {
        @usableFromInline
        let first: First

        @usableFromInline
        let second: Second

        @inlinable
        public init(first: First, second: Second) {
            self.first = first
            self.second = second
        }
    }
}

extension Async.Sequence.Concatenation: Sendable
where First: Sendable, Second: Sendable {}

extension Async.Sequence.Concatenation: AsyncSequence {
    public typealias Element = First.Element

    @inlinable
    public func makeAsyncIterator() -> Iterator {
        Iterator(first: first.makeAsyncIterator(), second: second.makeAsyncIterator())
    }
}

extension Async.Sequence.Concatenation: Swift.Equatable where First: Swift.Equatable, Second: Swift.Equatable {}
extension Async.Sequence.Concatenation: Swift.Hashable where First: Swift.Hashable, Second: Swift.Hashable {}
