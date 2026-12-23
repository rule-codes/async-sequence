public import _Concurrency

extension Async.Sequence {
    public struct Scan<Base: AsyncSequence, Output> {
        @usableFromInline
        let base: Base

        @usableFromInline
        let start: Start

        @usableFromInline
        let combine: Async.Sequence.Combination<Output, Base.Element, Output, Base.Failure>

        @usableFromInline
        init(base: Base, start: Start, combine: Async.Sequence.Combination<Output, Base.Element, Output, Base.Failure>) {
            self.base = base
            self.start = start
            self.combine = combine
        }
    }
}

extension Async.Sequence.Scan: AsyncSequence {
    public typealias Element = Output

    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(iterator: base.makeAsyncIterator(), start: start, combine: combine))
    }
}
