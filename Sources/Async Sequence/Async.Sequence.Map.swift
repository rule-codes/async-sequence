public import _Concurrency

extension Async.Sequence {
    public struct Map<Base: AsyncSequence, Output> {
        @usableFromInline
        let base: Base

        @usableFromInline
        let transform: Async.Sequence.Transform<Base.Element, Output, Base.Failure>

        @usableFromInline
        init(base: Base, transform: Async.Sequence.Transform<Base.Element, Output, Base.Failure>) {
            self.base = base
            self.transform = transform
        }
    }
}

extension Async.Sequence.Map: AsyncSequence {
    public typealias Element = Output

    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(iterator: base.makeAsyncIterator(), transform: transform))
    }
}
