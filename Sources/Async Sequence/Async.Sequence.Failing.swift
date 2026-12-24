public import _Concurrency

extension Async.Sequence {
    public struct Failing<Base: AsyncSequence, Failure: Swift.Error> {
        @usableFromInline
        let base: Base

        @usableFromInline
        let transform: (Base.Failure) -> Failure

        @inlinable
        public init(base: Base, transform: @escaping (Base.Failure) -> Failure) {
            self.base = base
            self.transform = transform
        }
    }
}

extension Async.Sequence.Failing: AsyncSequence {
    public typealias Element = Base.Element

    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(iterator: base.makeAsyncIterator(), transform: transform))
    }
}
