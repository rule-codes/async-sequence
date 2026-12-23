public import _Concurrency

extension Async.Sequence.Chunk {
    // swift-linter:disable:next domain nesting depth
    // REASON: an operator's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
    public struct Iterator {
        @usableFromInline
        var iterator: Base.AsyncIterator?

        @usableFromInline
        let boundary: Async.Sequence.Chunk<Base>.Boundary

        @usableFromInline
        var pending: [Base.Element]

        @usableFromInline
        init(iterator: Base.AsyncIterator?, boundary: Async.Sequence.Chunk<Base>.Boundary) {
            self.iterator = iterator
            self.boundary = boundary
            self.pending = []
        }
    }
}

extension Async.Sequence.Chunk.Iterator: AsyncIteratorProtocol {
    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Base.Failure) -> [Base.Element]? {
        while let element = try await iterator?.next(isolation: actor) {
            switch boundary {
            case .count(let count):
                pending.append(element)
                if pending.count < count { continue }
                defer { pending = [] }
                return pending

            case .neighbours(let belong):
                if let last = pending.last, try await !belong(last, element) {
                    defer { pending = [element] }
                    return pending
                }
                pending.append(element)
            }
        }
        iterator = nil
        defer { pending = [] }
        return pending.isEmpty ? nil : pending
    }
}
