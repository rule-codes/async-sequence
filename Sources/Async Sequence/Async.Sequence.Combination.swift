extension Async.Sequence {
    @usableFromInline
    enum Combination<First, Second, Output, Failure: Swift.Error> {
        case sync((First, Second) throws(Failure) -> Output)
        case async((First, Second) async throws(Failure) -> Output)
    }
}

extension Async.Sequence.Combination {
    @inlinable
    func callAsFunction(_ first: First, _ second: Second) async throws(Failure) -> Output {
        switch self {
        case .sync(let f): try f(first, second)
        case .async(let f): try await f(first, second)
        }
    }
}
