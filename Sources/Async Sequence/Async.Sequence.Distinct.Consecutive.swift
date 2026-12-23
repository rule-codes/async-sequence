public import _Concurrency

extension Async.Sequence.Distinct {
    public struct Consecutive {
        @usableFromInline
        let base: Base

        @usableFromInline
        let areEqual: Async.Sequence.Comparison<Base.Element, Base.Failure>

        @usableFromInline
        init(base: Base, areEqual: Async.Sequence.Comparison<Base.Element, Base.Failure>) {
            self.base = base
            self.areEqual = areEqual
        }
    }
}

extension Async.Sequence.Distinct.Consecutive: AsyncSequence {
    public typealias Element = Base.Element

    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(iterator: base.makeAsyncIterator(), areEqual: areEqual))
    }
}
