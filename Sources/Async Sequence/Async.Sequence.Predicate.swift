extension Async.Sequence {
    @usableFromInline
    enum Predicate<Input, Failure: Swift.Error> {
        case sync((Input) -> Bool)
        case async((Input) async -> Bool)
        case syncThrowing((Input) throws(Failure) -> Bool)
        case asyncThrowing((Input) async throws(Failure) -> Bool)
    }
}

extension Async.Sequence.Predicate {
    @inlinable
    func callAsFunction(_ input: Input) async throws(Failure) -> Bool {
        switch self {
        case .sync(let f): f(input)
        case .async(let f): await f(input)
        case .syncThrowing(let f): try f(input)
        case .asyncThrowing(let f): try await f(input)
        }
    }
}
