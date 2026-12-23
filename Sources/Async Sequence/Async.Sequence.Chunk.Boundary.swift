public import _Concurrency

extension Async.Sequence.Chunk {
    // swift-linter:disable:next domain nesting depth
    // REASON: the boundary of a chunk depends on the element and failure types of the chunk it is nested in.
    @usableFromInline
    enum Boundary {
        case count(Int)
        case neighbours(Async.Sequence.Comparison<Base.Element, Base.Failure>)
    }
}
