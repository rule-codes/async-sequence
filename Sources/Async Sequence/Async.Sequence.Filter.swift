public import _Concurrency

extension Async.Sequence {
    public struct Filter<Base: AsyncSequence> {
        @usableFromInline
        let base: Base

        @usableFromInline
        let predicate: Async.Sequence.Predicate<Base.Element, Base.Failure>

        @usableFromInline
        init(base: Base, predicate: Async.Sequence.Predicate<Base.Element, Base.Failure>) {
            self.base = base
            self.predicate = predicate
        }
    }
}

extension Async.Sequence.Filter: AsyncSequence {
    public typealias Element = Base.Element

    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(iterator: base.makeAsyncIterator(), predicate: predicate))
    }
}
