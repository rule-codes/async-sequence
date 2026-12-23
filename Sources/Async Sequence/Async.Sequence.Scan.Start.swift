public import _Concurrency

extension Async.Sequence.Scan {
    // swift-linter:disable:next domain nesting depth
    // REASON: the start of a fold depends on the element and output types of the fold it is nested in.
    @usableFromInline
    enum Start {
        case value(Output)
        case element((Base.Element) -> Output)
    }
}
