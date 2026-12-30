public import _Concurrency

extension Async.Sequence {
    public struct Elements<Base: Swift::Sequence> {
        @usableFromInline
        let base: Base

        @inlinable
        public init(base: Base) {
            self.base = base
        }
    }
}

extension Async.Sequence.Elements: Sendable
where Base: Sendable {}

extension Async.Sequence.Elements: AsyncSequence {
    public typealias Element = Base.Element

    @inlinable
    public func makeAsyncIterator() -> Iterator {
        Iterator(iterator: base.makeIterator())
    }
}

extension Async.Sequence.Elements: Swift.Equatable where Base: Swift.Equatable {}
extension Async.Sequence.Elements: Swift.Hashable where Base: Swift.Hashable {}
