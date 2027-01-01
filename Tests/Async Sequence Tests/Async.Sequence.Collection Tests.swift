import Async_Sequence
import Async_Sequence_Operators
import Standard_Library_Extensions_Test_Support
import Testing

enum `Async.Sequence.Collection Tests` {}

extension `Async.Sequence.Collection Tests` {
    typealias Fault = Steps<Int>.Fault

    @Suite(.hang)
    struct `A collection takes every element or the failure` {
        private let values = [3, 1, 4, 1, 5]

        @Test
        func `Collections match those of the array`() async throws(Fault) {
            #expect(try await Array(Steps(values)) == values)
            #expect(try await ContiguousArray(Steps(values)) == ContiguousArray(values))
            #expect(try await Set(Steps(values)) == Set(values))
            #expect(
                try await Dictionary(Steps(values).map { ($0 % 2, $0) }, uniquingKeysWith: { $0 * 10 + $1 })
                    == Dictionary(values.map { ($0 % 2, $0) }, uniquingKeysWith: { $0 * 10 + $1 })
            )
            #expect(try await Dictionary(grouping: Steps(values)) { $0 % 2 } == Dictionary(grouping: values) { $0 % 2 })
            #expect(await Array(values.async) == values)
            #expect(await Dictionary(grouping: values.async) { $0 % 2 } == Dictionary(grouping: values) { $0 % 2 })
        }

        @Test(arguments: [0, 2, 4])
        func `A failure of the source is thrown`(position: Int) async {
            let source = Steps(values, failing: position)
            await #expect(throws: Fault.upstream) { try await Array(source) }
            await #expect(throws: Fault.upstream) { try await Set(source) }
            await #expect(throws: Fault.upstream) { try await Dictionary(source.map { ($0, $0) }, uniquingKeysWith: { $0 + $1 }) }
            await #expect(throws: Fault.upstream) { try await Dictionary(grouping: source) { $0 } }
        }

        @Test
        func `A failure of the closure is thrown`() async {
            let source = Steps(values)
            await #expect(throws: Fault.upstream) {
                try await Dictionary(grouping: source) { value throws(Fault) -> Int in
                    if value == 5 { throw .upstream }
                    return value
                }
            }
            await #expect(throws: Fault.upstream) {
                try await Dictionary(source.map { ($0, $0) }) { _, _ throws(Fault) -> Int in throw .upstream }
            }
        }

        @Test
        func `Cancellation of the source is thrown`() async {
            let task = Task {
                unsafe withUnsafeCurrentTask { task in unsafe task?.cancel() }
                await #expect(throws: Fault.cancelled) { try await Array(Steps([], endless: 1)) }
            }
            await task.value
        }

        @Test
        func `A synchronous sequence gives its elements and ends when its task is cancelled`() async {
            let outcome = await Outcome<Int, Never>(values.async)
            #expect(outcome.values == values && outcome.late == 0)
            let task = Task { await Outcome<Int, Never>((0...).async, cancellingAfter: 3).values }
            #expect(await task.value == [0, 1, 2])
        }
    }
}
