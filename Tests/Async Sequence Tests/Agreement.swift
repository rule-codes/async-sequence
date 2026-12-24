import Async_Sequence
import Async_Sequence_Operators
import Testing

@MainActor
func agreement<Output: AsyncSequence>(
    _ apply: @escaping @MainActor (Steps<Int>) -> Output,
    with model: ([Int]) -> [Output.Element],
    failing partial: (([Int]) -> [Output.Element])? = nil,
    comparing equal: (Output.Element, Output.Element) -> Bool,
    sourceLocation: SourceLocation = #_sourceLocation
) async where Output.Failure == Steps<Int>.Fault {
    for values in [[], [4], [1, 1, 2, 12, 13, 13, 5], Array(1...6)] {
        let outcome = await Outcome(apply(Steps(values)))
        #expect(
            outcome.values.elementsEqual(model(values), by: equal) && outcome.failures.isEmpty && outcome.late == 0,
            "\(values) gave \(outcome)",
            sourceLocation: sourceLocation
        )
    }
    let values = [1, 1, 2, 12, 13, 13, 5]
    for position in [0, 3, 6] {
        let outcome = await Outcome(apply(Steps(values, failing: position)))
        let expected = partial?(Array(values.prefix(position))) ?? model(Array(values.prefix(position)))
        #expect(
            outcome.values.elementsEqual(expected, by: equal) && outcome.failures == [.upstream] && outcome.late == 0,
            "a failure at \(position) gave \(outcome)",
            sourceLocation: sourceLocation
        )
    }
    let cancelled = Task { @MainActor in
        await Outcome(apply(Steps(values, endless: 7)), cancellingAfter: 1).failures
    }
    #expect(await cancelled.value == [.cancelled], sourceLocation: sourceLocation)
}

@MainActor
func agreement<Output: AsyncSequence>(
    _ apply: @escaping @MainActor (Steps<Int>) -> Output,
    with model: ([Int]) -> [Output.Element],
    failing partial: (([Int]) -> [Output.Element])? = nil,
    sourceLocation: SourceLocation = #_sourceLocation
) async where Output.Failure == Steps<Int>.Fault, Output.Element: Equatable {
    await agreement(apply, with: model, failing: partial, comparing: { $0 == $1 }, sourceLocation: sourceLocation)
}
