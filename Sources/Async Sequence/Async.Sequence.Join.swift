public import _Concurrency

extension Async.Sequence {
    public struct Join<Base: AsyncSequence>
    where Base.Element: AsyncSequence, Base.Element.Failure == Base.Failure {
        @usableFromInline
        let base: Base

        @inlinable
        public init(base: Base) {
            self.base = base
        }
    }
}

extension Async.Sequence.Join: Sendable
where Base: Sendable {}

extension Async.Sequence.Join: AsyncSequence {
    public typealias Element = Base.Element.Element

    @inlinable
    public func makeAsyncIterator() -> Iterator {
        Iterator(iterator: base.makeAsyncIterator())
    }
}

extension Async.Sequence.Join: Swift.Equatable where Base: Swift.Equatable {}
extension Async.Sequence.Join: Swift.Hashable where Base: Swift.Hashable {}
