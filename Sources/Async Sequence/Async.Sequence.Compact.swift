public import _Concurrency

extension Async.Sequence {
    public struct Compact<Base: AsyncSequence, Wrapped>
    where Base.Element == Wrapped? {
        @usableFromInline
        let base: Base

        @inlinable
        public init(base: Base) {
            self.base = base
        }
    }
}

extension Async.Sequence.Compact: Sendable
where Base: Sendable {}

extension Async.Sequence.Compact: AsyncSequence {
    public typealias Element = Wrapped

    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(iterator: base.makeAsyncIterator()))
    }
}

extension Async.Sequence.Compact: Swift.Equatable where Base: Swift.Equatable, Wrapped: Swift.Equatable {}
extension Async.Sequence.Compact: Swift.Hashable where Base: Swift.Hashable, Wrapped: Swift.Hashable {}
