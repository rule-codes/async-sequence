extension Async.Sequence {
    /// The closure an operator applies to each element: synchronous, or one that may suspend.
    @usableFromInline
    enum Transform<Input, Output> {
        case sync((Input) -> Output)
        case async((Input) async -> Output)
    }
}
