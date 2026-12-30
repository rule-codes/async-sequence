public import _Concurrency

extension Async.Sequence {
    public struct Pairs<Base: AsyncSequence> {
        @usableFromInline
        let base: Base

        @inlinable
        public init(base: Base) {
            self.base = base
        }
    }
}

extension Async.Sequence.Pairs: Sendable
where Base: Sendable {}

extension Async.Sequence.Pairs: AsyncSequence {
    public typealias Element = (Base.Element, Base.Element)

    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(iterator: base.makeAsyncIterator()))
    }
}

extension Async.Sequence.Pairs: Swift.Equatable where Base: Swift.Equatable {}
extension Async.Sequence.Pairs: Swift.Hashable where Base: Swift.Hashable {}
