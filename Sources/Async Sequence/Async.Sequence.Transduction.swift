public import _Concurrency

extension Async.Sequence {
    public struct Transduction<Base: AsyncSequence, State, Output> {
        @usableFromInline
        let base: Base

        @usableFromInline
        let transducer: Async.Sequence.Transducer<Base.Element, State, Output>

        @inlinable
        public init(base: Base, transducer: Async.Sequence.Transducer<Base.Element, State, Output>) {
            self.base = base
            self.transducer = transducer
        }
    }
}

extension Async.Sequence.Transduction: AsyncSequence {
    public typealias Element = Output

    @inlinable
    public func makeAsyncIterator() -> Async.Sequence.Sealed<Iterator> {
        Async.Sequence.Sealed(Iterator(iterator: base.makeAsyncIterator(), transducer: transducer))
    }
}
