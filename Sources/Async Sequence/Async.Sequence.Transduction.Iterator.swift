public import _Concurrency

extension Async.Sequence.Transduction {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.AsyncIterator?

        @usableFromInline
        let transducer: Async.Sequence.Transducer<Base.Element, State, Output>

        @usableFromInline
        var state: State

        @usableFromInline
        var pending: ArraySlice<Output>

        @usableFromInline
        init(iterator: Base.AsyncIterator, transducer: Async.Sequence.Transducer<Base.Element, State, Output>) {
            self.iterator = iterator
            self.transducer = transducer
            self.state = transducer.initial()
            self.pending = []
        }
    }
}

extension Async.Sequence.Transduction.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Base.Failure) -> Output? {
        while pending.isEmpty, iterator != nil {
            if let element = try await iterator?.next(isolation: actor) {
                pending = ArraySlice(transducer.step(element, &state))
            } else {
                iterator = nil
                pending = ArraySlice(transducer.complete(&state))
            }
        }
        return pending.popFirst()
    }
}
