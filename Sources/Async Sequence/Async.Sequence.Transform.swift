extension Async.Sequence {
    @usableFromInline
    enum Transform<Input, Output, Failure: Swift.Error> {
        case sync((Input) -> Output)
        case async((Input) async -> Output)
        case syncThrowing((Input) throws(Failure) -> Output)
        case asyncThrowing((Input) async throws(Failure) -> Output)
    }
}

extension Async.Sequence.Transform {
    @inlinable
    func callAsFunction(_ input: Input) async throws(Failure) -> Output {
        switch self {
        case .sync(let f): f(input)
        case .async(let f): await f(input)
        case .syncThrowing(let f): try f(input)
        case .asyncThrowing(let f): try await f(input)
        }
    }
}
