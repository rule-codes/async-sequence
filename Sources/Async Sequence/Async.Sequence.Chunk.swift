public import Cardinal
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

        @inlinable
        public init(base: Base, count: Cardinal) {
            self.init(base: base, boundary: .count(Int(clamping: Swift::max(.one, count))))
        }

        @inlinable
        public init(base: Base, belong: @escaping (Base.Element, Base.Element) throws(Base.Failure) -> Bool) {
            self.init(base: base, boundary: .neighbours(.sync(belong)))
        }

        @inlinable
        public init(base: Base, belong: @escaping (Base.Element, Base.Element) async throws(Base.Failure) -> Bool) {
            self.init(base: base, boundary: .neighbours(.async(belong)))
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
