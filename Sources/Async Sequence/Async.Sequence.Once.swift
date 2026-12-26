public import _Concurrency

extension Async.Sequence {
    public struct Once<Element, Failure: Swift.Error> {
        @usableFromInline
        let element: Element

        @inlinable
        public init(element: Element) {
            self.element = element
        }
    }
}

extension Async.Sequence.Once: Sendable
where Element: Sendable {}

extension Async.Sequence.Once: AsyncSequence {
    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(element: element))
    }
}

extension Async.Sequence.Once: Swift.Equatable where Element: Swift.Equatable, Failure: Swift.Equatable {}
extension Async.Sequence.Once: Swift.Hashable where Element: Swift.Hashable, Failure: Swift.Hashable {}
