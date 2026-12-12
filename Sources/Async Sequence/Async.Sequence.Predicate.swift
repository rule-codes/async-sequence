extension Async.Sequence {
    @usableFromInline
    enum Predicate<Input> {
        case sync((Input) -> Bool)
        case async((Input) async -> Bool)
    }
}
