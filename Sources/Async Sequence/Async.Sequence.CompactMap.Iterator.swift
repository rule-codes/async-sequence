public import _Concurrency

extension Async.Sequence.CompactMap {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var baseIterator: Base.AsyncIterator

        /// Set once `next` has returned `nil`, so every later call returns `nil`
        /// without pulling from the base again.
        @usableFromInline
        var finished: Bool

        @usableFromInline
        let transform: Async.Sequence.Transform<Base.Element, Output?>

        @usableFromInline
        init(
            baseIterator: Base.AsyncIterator,
            transform: Async.Sequence.Transform<Base.Element, Output?>
        ) {
            self.baseIterator = baseIterator
            self.finished = false
            self.transform = transform
        }
    }
}

extension Async.Sequence.CompactMap.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        // swift-linter:disable:next existential parameter
        // REASON: AsyncIteratorProtocol's `next(isolation:)` takes the caller's actor as `isolated (any Actor)?`; this is how the closures run in the caller's isolation.
        // swiftlint:disable:next no_any_protocol_existential
        isolation actor: isolated (any Actor)? = #isolation
    ) async -> Output? {
        guard !finished else { return nil }
        while true {
            let element: Base.Element?
            do throws(Base.Failure) {
                element = try await baseIterator.next(isolation: actor)
            } catch {
                finished = true
                return nil
            }
            guard let element else {
                finished = true
                return nil
            }
            let result: Output?
            switch transform {
            case .sync(let f): result = f(element)
            case .async(let f): result = await f(element)
            }
            if let output = result {
                return output
            }
        }
    }
}
