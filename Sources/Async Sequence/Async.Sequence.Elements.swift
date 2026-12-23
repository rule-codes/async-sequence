public import _Concurrency

extension Async.Sequence {
    public struct Elements<Base: Swift::Sequence> {
        @usableFromInline
        let base: Base

        @usableFromInline
        init(base: Base) {
            self.base = base
        }
    }
}

extension Async.Sequence.Elements: Sendable
where Base: Sendable {}

extension Async.Sequence.Elements: AsyncSequence {
    public typealias Element = Base.Element

    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(iterator: base.makeIterator()))
    }
}
