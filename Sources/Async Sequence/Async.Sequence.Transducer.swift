extension Async.Sequence {
    public struct Transducer<Input, State, Output> {
        @usableFromInline
        let initial: () -> State

        @usableFromInline
        let step: (Input, inout State) -> [Output]

        @usableFromInline
        let complete: (inout State) -> [Output]

        @inlinable
        public init(
            initial: @escaping () -> State,
            step: @escaping (Input, inout State) -> [Output],
            complete: @escaping (inout State) -> [Output]
        ) {
            self.initial = initial
            self.step = step
            self.complete = complete
        }
    }
}
