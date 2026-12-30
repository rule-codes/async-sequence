public import _Concurrency

extension Async.Sequence.Witness {
    // swift-linter:disable:next domain nesting depth
    // REASON: a sequence's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var advance: (() async throws(Failure) -> Element?)?

        @inlinable
        public init(_ next: @escaping () async throws(Failure) -> Element?) {
            self.advance = next
        }
    }
}

extension Async.Sequence.Witness.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Failure) -> Element? {
        do throws(Failure) {
            if let element = try await advance?() { return element }
        } catch {
            advance = nil
            throw error
        }
        advance = nil
        return nil
    }
}
