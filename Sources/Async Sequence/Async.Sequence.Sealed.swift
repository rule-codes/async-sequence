public import _Concurrency

extension Async.Sequence {
    public struct Sealed<Iterator: AsyncIteratorProtocol> {
        @usableFromInline
        var iterator: Iterator?

        @usableFromInline
        package init(_ iterator: Iterator) {
            self.iterator = iterator
        }
    }
}

extension Async.Sequence.Sealed: AsyncIteratorProtocol {
    public typealias Element = Iterator.Element
    public typealias Failure = Iterator.Failure

    @inlinable
    public mutating func next(
        isolation actor: isolated (any Actor)? = #isolation
    ) async throws(Iterator.Failure) -> Iterator.Element? {
        do throws(Iterator.Failure) {
            if let element = try await iterator?.next(isolation: actor) { return element }
        } catch {
            iterator = nil
            throw error
        }
        iterator = nil
        return nil
    }
}

extension Async.Sequence.Sealed: Swift.Sendable where Iterator: Swift.Sendable {}
extension Async.Sequence.Sealed: Swift.Equatable where Iterator: Swift.Equatable {}
extension Async.Sequence.Sealed: Swift.Hashable where Iterator: Swift.Hashable {}
