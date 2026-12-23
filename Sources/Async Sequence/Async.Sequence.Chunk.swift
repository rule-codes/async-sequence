public import _Concurrency

extension Async.Sequence {
    public struct Chunk<Base: AsyncSequence> {
        @usableFromInline
        let base: Base

        @usableFromInline
        let boundary: Boundary

        @usableFromInline
        init(base: Base, boundary: Boundary) {
            self.base = base
            self.boundary = boundary
        }
    }
}

extension Async.Sequence.Chunk: AsyncSequence {
    public typealias Element = [Base.Element]

    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(iterator: base.makeAsyncIterator(), boundary: boundary))
    }
}
