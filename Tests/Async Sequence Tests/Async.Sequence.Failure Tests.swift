import Async_Sequence
import Async_Sequence_Operators
import Either
import Testing

enum `Async.Sequence.Failure Tests` {}

extension `Async.Sequence.Failure Tests` {
    enum Refusal: Swift.Error, Equatable {
        case refused
    }

    typealias Fault = Steps<Int>.Fault

    fileprivate static func half(_ value: Int) throws(Refusal) -> Int {
        guard value % 2 == 0 else { throw .refused }
        return value / 2
    }

    fileprivate static func later(_ value: Int) async throws(Refusal) -> Int {
        return try half(value)
    }

    fileprivate static func segment(_ value: Int) throws(Refusal) -> Steps<Int> {
        Steps([try half(value)])
    }

    fileprivate static func pair(_ value: Int) throws(Refusal) -> Produce<Int> {
        Produce([try half(value), value])
    }

    @Suite(.timeLimit(.minutes(1)))
    struct `A sequence whose type is hidden keeps its failure type` {
        @Test
        func `The error of the hidden source comes out after its elements`() async {
            let hidden: any AsyncSequence<Int, Fault> = Steps([1, 2, 3], failing: 2)
            var values: [Int] = []
            var failures: [Fault] = []
            do throws(Fault) {
                for try await value in hidden { values.append(value) }
            } catch {
                failures.append(error)
            }
            #expect(values == [1, 2] && failures == [.upstream])
        }
    }

    @Suite(.timeLimit(.minutes(1)))
    struct `A closure's error is in the failure type and ends the sequence` {
        @Test
        func `Over a source that cannot fail it is the closure's own error`() async {
            let source = Produce([2, 4, 5, 6])
            let mapped = await Outcome<Int, Refusal>(source.map(half))
            #expect(mapped.values == [1, 2] && mapped.failures == [.refused] && mapped.late == 0)
            let awaited = await Outcome<Int, Refusal>(source.map(later))
            #expect(awaited.values == [1, 2] && awaited.failures == [.refused] && awaited.late == 0)
            let filtered = await Outcome<Int, Refusal>(source.filter { value throws(Refusal) in try half(value) > 1 })
            #expect(filtered.values == [4] && filtered.failures == [.refused] && filtered.late == 0)
            let compacted = await Outcome<Int, Refusal>(
                source.compactMap { value throws(Refusal) -> Int? in try half(value) > 1 ? value : nil }
            )
            #expect(compacted.values == [4] && compacted.failures == [.refused] && compacted.late == 0)
            let flat = await Outcome<Int, Refusal>(source.flatMap(pair))
            #expect(flat.values == [1, 2, 2, 4] && flat.failures == [.refused] && flat.late == 0)
        }

        @Test
        func `Over a source with another error it is either of the two`() async {
            let closure = await Outcome<Int, Either<Fault, Refusal>>(Steps([2, 5, 6]).map(half))
            #expect(closure.values == [1] && closure.failures == [.right(.refused)] && closure.late == 0)
            let source = await Outcome<Int, Either<Fault, Refusal>>(Steps([2, 5, 6], failing: 1).map(later))
            #expect(source.values == [1] && source.failures == [.left(.upstream)] && source.late == 0)
            let filtered = await Outcome<Int, Either<Fault, Refusal>>(
                Steps([2, 5, 6]).filter { value throws(Refusal) in try half(value) > 0 }
            )
            #expect(filtered.values == [2] && filtered.failures == [.right(.refused)] && filtered.late == 0)
            let compacted = await Outcome<Int, Either<Fault, Refusal>>(
                Steps([2, 5, 6]).compactMap { value throws(Refusal) -> Int? in try half(value) }
            )
            #expect(compacted.values == [1] && compacted.failures == [.right(.refused)] && compacted.late == 0)
        }

        @Test
        func `A closure that cannot fail keeps the source's own error, also over a source written in place`() async {
            let mapped = Steps([2, 5], failing: 1).map { $0 * 2 }
            #expect(type(of: mapped) == Async.Sequence.Map<Steps<Int>, Int>.self)
            let outcome = await Outcome<Int, Fault>(mapped)
            #expect(outcome.values == [4] && outcome.failures == [.upstream] && outcome.late == 0)
            let flat = Steps([2, 5]).flatMap { Steps([$0]) }
            #expect(type(of: flat) == Async.Sequence.Join<Async.Sequence.Map<Steps<Int>, Steps<Int>>>.self)
        }

        @Test
        func `flatMap tells the errors of base, closure and segment apart`() async {
            typealias Three = Either<Either<Fault, Refusal>, Fault>
            let base = await Outcome<Int, Three>(Steps([2, 4], failing: 1).flatMap(segment))
            #expect(base.values == [1] && base.failures == [.left(.left(.upstream))] && base.late == 0)
            let closure = await Outcome<Int, Three>(Steps([2, 5]).flatMap(segment))
            #expect(closure.values == [1] && closure.failures == [.left(.right(.refused))] && closure.late == 0)
            let inner = await Outcome<Int, Three>(
                Steps([2, 4]).flatMap { value throws(Refusal) in Steps([try half(value)], failing: 0) }
            )
            #expect(inner.values == [] && inner.failures == [.right(.upstream)] && inner.late == 0)
        }

        @Test
        func `A fold, a comparison and a boundary may throw the source's error`() async {
            let scanned = await Outcome(
                Steps([1, 2, 3]).scan(0) { sum, value throws(Fault) in
                    if value == 3 { throw .upstream }
                    return sum + value
                }
            )
            #expect(scanned.values == [1, 3] && scanned.failures == [.upstream] && scanned.late == 0)
            let chunked = await Outcome(
                Steps([1, 2, 3]).chunked { _, value throws(Fault) in
                    if value == 3 { throw .upstream }
                    return false
                }
            )
            #expect(chunked.values == [[1]] && chunked.failures == [.upstream] && chunked.late == 0)
        }

        @Test
        func `A failure can be changed`() async {
            let outcome = await Outcome<Int, Refusal>(Steps([1, 2], failing: 1).failure { _ in .refused })
            #expect(outcome.values == [1] && outcome.failures == [.refused] && outcome.late == 0)
        }
    }
}
