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

        @inlinable
        public init(base: Base, isIncluded: @escaping (Base.Element) -> Bool) {
            self.init(base: base, predicate: Async.Sequence.Predicate.sync(isIncluded))
        }

        @inlinable
        public init(base: Base, isIncluded: @escaping (Base.Element) async -> Bool) {
            self.init(base: base, predicate: Async.Sequence.Predicate.async(isIncluded))
        }

        @_disfavoredOverload
        @inlinable
        public init(base: Base, isIncluded: @escaping (Base.Element) throws(Base.Failure) -> Bool) {
            self.init(base: base, predicate: Async.Sequence.Predicate.syncThrowing(isIncluded))
        }

        @_disfavoredOverload
        @inlinable
        public init(base: Base, isIncluded: @escaping (Base.Element) async throws(Base.Failure) -> Bool) {
            self.init(base: base, predicate: Async.Sequence.Predicate.asyncThrowing(isIncluded))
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
