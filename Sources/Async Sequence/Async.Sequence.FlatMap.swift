public import _Concurrency

extension Async.Sequence {
    public struct FlatMap<Base: AsyncSequence, Segment: AsyncSequence> {
        @usableFromInline
        let base: Base

        @usableFromInline
        let transform: Async.Sequence.Transform<Base.Element, Segment>

        @usableFromInline
        init(base: Base, transform: Async.Sequence.Transform<Base.Element, Segment>) {
            self.base = base
            self.transform = transform
        }
    }
}

extension Async.Sequence.FlatMap: AsyncSequence {
    public typealias Element = Segment.Element

    @inlinable
    public func makeAsyncIterator() -> Iterator {
        Iterator(baseIterator: base.makeAsyncIterator(), transform: transform)
    }
}
