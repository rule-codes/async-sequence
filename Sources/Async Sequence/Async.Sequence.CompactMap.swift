public import _Concurrency

extension Async.Sequence {
    public struct CompactMap<Base: AsyncSequence, Output> {
        @usableFromInline
        let base: Base

        @usableFromInline
        let transform: Async.Sequence.Transform<Base.Element, Output?>

        @usableFromInline
        init(base: Base, transform: Async.Sequence.Transform<Base.Element, Output?>) {
            self.base = base
            self.transform = transform
        }
    }
}

extension Async.Sequence.CompactMap: AsyncSequence {
    public typealias Element = Output

    @inlinable
    public func makeAsyncIterator() -> Iterator {
        Iterator(baseIterator: base.makeAsyncIterator(), transform: transform)
    }
}
