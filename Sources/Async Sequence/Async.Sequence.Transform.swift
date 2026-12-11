extension Async.Sequence {
    @usableFromInline
    enum Transform<Input, Output> {
        case sync((Input) -> Output)
        case async((Input) async -> Output)
    }
}
