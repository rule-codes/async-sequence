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

        @inlinable
        public init(base: Base, transform: @escaping (Base.Element) -> Output) {
            self.init(base: base, transform: Async.Sequence.Transform.sync(transform))
        }

        @inlinable
        public init(base: Base, transform: @escaping (Base.Element) async -> Output) {
            self.init(base: base, transform: Async.Sequence.Transform.async(transform))
        }

        @_disfavoredOverload
        @inlinable
        public init(base: Base, transform: @escaping (Base.Element) throws(Base.Failure) -> Output) {
            self.init(base: base, transform: Async.Sequence.Transform.syncThrowing(transform))
        }

        @_disfavoredOverload
        @inlinable
        public init(base: Base, transform: @escaping (Base.Element) async throws(Base.Failure) -> Output) {
            self.init(base: base, transform: Async.Sequence.Transform.asyncThrowing(transform))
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
