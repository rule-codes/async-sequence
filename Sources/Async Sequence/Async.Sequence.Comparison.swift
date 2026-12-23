extension Async.Sequence {
    @usableFromInline
    enum Comparison<Element, Failure: Swift.Error> {
        case sync((Element, Element) throws(Failure) -> Bool)
        case async((Element, Element) async throws(Failure) -> Bool)
    }
}

extension Async.Sequence.Comparison {
    @inlinable
    func callAsFunction(_ first: Element, _ second: Element) async throws(Failure) -> Bool {
        switch self {
        case .sync(let f): try f(first, second)
        case .async(let f): try await f(first, second)
        }
    }
}
