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

        @inlinable
        public init(base: Base, initial: Output, combine: @escaping (Output, Base.Element) throws(Base.Failure) -> Output) {
            self.init(base: base, start: .value(initial), combine: Async.Sequence.Combination.sync(combine))
        }

        @inlinable
        public init(base: Base, initial: Output, combine: @escaping (Output, Base.Element) async throws(Base.Failure) -> Output) {
            self.init(base: base, start: .value(initial), combine: Async.Sequence.Combination.async(combine))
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

extension Async.Sequence.Scan where Output == Base.Element {
    @inlinable
    public init(base: Base, combine: @escaping (Base.Element, Base.Element) throws(Base.Failure) -> Base.Element) {
        self.init(base: base, start: .element { $0 }, combine: Async.Sequence.Combination.sync(combine))
    }

    @inlinable
    public init(base: Base, combine: @escaping (Base.Element, Base.Element) async throws(Base.Failure) -> Base.Element) {
        self.init(base: base, start: .element { $0 }, combine: Async.Sequence.Combination.async(combine))
    }
}
