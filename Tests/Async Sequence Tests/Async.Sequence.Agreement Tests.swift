import Async_Sequence
import Async_Sequence_Operators
import Cardinal
import Standard_Library_Extensions_Test_Support
import Testing

enum `Async.Sequence.Agreement Tests` {}

extension `Async.Sequence.Agreement Tests` {
    @MainActor
    @Suite(.hang)
    struct `Each operator gives what an array gives, passes one failure on and then ends` {
        private static func runs(_ values: [Int], by belong: (Int, Int) -> Bool) -> [[Int]] {
            guard let first = values.first else { return [] }
            var runs: [[Int]] = []
            var run = [first]
            for (last, value) in zip(values, values.dropFirst()) {
                if !belong(last, value) {
                    runs.append(run)
                    run = []
                }
                run.append(value)
            }
            return runs + [run]
        }

        private static func folds(_ values: [Int], from first: Int) -> [Int] {
            values.indices.map { values[...$0].reduce(first, +) }
        }

        private static func between(_ values: [Int], _ separator: [Int]) -> [Int] {
            Array(values.map { [$0] }.joined(separator: separator))
        }

        private static func later<Value>(_ value: Value) async -> Value {
            return value
        }

        @Test
        func `map`() async {
            await agreement({ $0.map { $0 * 10 } }, with: { $0.map { $0 * 10 } })
            await agreement(
                { source -> Async.Sequence.Map<Steps<Int>, Int> in
                    source.map { (value: Int) async -> Int in await Self.later(value * 10) }
                },
                with: { $0.map { $0 * 10 } }
            )
        }

        @Test
        func `filter`() async {
            await agreement({ $0.filter { $0 % 2 == 1 } }, with: { $0.filter { $0 % 2 == 1 } })
            await agreement(
                { source -> Async.Sequence.Filter<Steps<Int>> in
                    source.filter { (value: Int) async -> Bool in await Self.later(value % 2 == 1) }
                },
                with: { $0.filter { $0 % 2 == 1 } }
            )
        }

        @Test
        func `compactMap and compacted`() async {
            await agreement({ $0.compactMap { $0 > 1 ? "\($0)" : nil } }, with: { $0.compactMap { $0 > 1 ? "\($0)" : nil } })
            await agreement({ $0.map { $0 > 1 ? $0 : nil }.compacted() }, with: { $0.filter { $0 > 1 } })
            await agreement(
                { source -> Async.Sequence.Compact<Async.Sequence.Map<Steps<Int>, Int?>, Int> in
                    source.compactMap { (value: Int) async -> Int? in await Self.later(value > 1 ? value : nil) }
                },
                with: { $0.filter { $0 > 1 } }
            )
        }

        @Test
        func `flatMap and joined`() async {
            let model: ([Int]) -> [Int] = { $0.flatMap { Array(repeating: $0, count: $0 % 3) } }
            await agreement({ $0.flatMap { Steps(Array(repeating: $0, count: $0 % 3)) } }, with: model)
            await agreement({ $0.flatMap { Array(repeating: $0, count: $0 % 3).async } }, with: model)
            await agreement({ $0.map { Steps(Array(repeating: $0, count: $0 % 3)) }.joined() }, with: model)
            await agreement({ $0.map { Array(repeating: $0, count: $0 % 3).async }.joined() }, with: model)
            await agreement(
                { source -> Async.Sequence.Join<Async.Sequence.Map<Steps<Int>, Steps<Int>>> in
                    source.flatMap { (value: Int) async -> Steps<Int> in await Self.later(Steps(Array(repeating: value, count: value % 3))) }
                },
                with: model
            )
            await agreement(
                {
                    source
                        -> Async.Sequence.Join<
                            Async.Sequence.Map<Async.Sequence.Map<Steps<Int>, Produce<Int>>, Async.Sequence.Failing<Produce<Int>, Steps<Int>.Fault>>
                        > in
                    source.flatMap { (value: Int) async -> Produce<Int> in await Self.later(Produce(Array(repeating: value, count: value % 3))) }
                },
                with: model
            )
        }

        @Test
        func `A segment's failure ends flatMap and joined`() async {
            await agreement({ source in [0].async.flatMap { _ in source } }, with: { $0 })
            await agreement(
                { source in
                    let segments = [0].async.map { _ in source }
                    return segments.joined()
                },
                with: { $0 }
            )
            await agreement({ source in Steps([1, 2]).flatMap { $0 == 1 ? Steps([0]) : source } }, with: { [0] + $0 })
        }

        @Test
        func `transduced`() async {
            let pairs = Async.Sequence.Transducer<Int, Int?, Int>(
                initial: { nil },
                step: { element, held in
                    guard let first = held.take() else {
                        held = element
                        return []
                    }
                    return [first, element, first + element]
                },
                complete: { held in held.map { [$0, -1] } ?? [] }
            )
            let whole: ([Int]) -> [Int] = { values in
                stride(from: 0, to: values.indices.last ?? 0, by: 2).flatMap { [values[$0], values[$0 + 1], values[$0] + values[$0 + 1]] }
            }
            await agreement(
                { $0.transduced(by: pairs) },
                with: { values in whole(values) + values.suffix(values.count % 2).flatMap { [$0, -1] } },
                failing: whole
            )
        }

        @Test
        func `concatenated`() async {
            await agreement({ $0.concatenated(with: Steps([8, 9])) }, with: { $0 + [8, 9] }, failing: { $0 })
            await agreement({ Steps([8, 9]).concatenated(with: $0) }, with: { [8, 9] + $0 })
        }

        @Test
        func `interspersed`() async {
            await agreement({ $0.interspersed(with: 0) }, with: { Self.between($0, [0]) })
            await agreement({ $0.interspersed(with: Steps([0, 9])) }, with: { Self.between($0, [0, 9]) })
            await agreement({ $0.interspersed(with: Steps([])) }, with: { $0 })
        }

        @Test
        func `A separator's failure is passed on`() async {
            let outcome = await Outcome(Steps([1, 2, 3]).interspersed(with: Steps([0, 9], failing: 1)))
            #expect(outcome.values == [1, 0])
            #expect(outcome.failures == [.upstream])
            #expect(outcome.late == 0)
        }

        @Test
        func `pairs`() async {
            await agreement({ $0.pairs() }, with: { Array(zip($0, $0.dropFirst())) }, comparing: ==)
        }

        @Test
        func `scan`() async {
            await agreement({ $0.scan(100) { $0 + $1 } }, with: { Self.folds($0, from: 100) })
            await agreement({ $0.scan { $0 + $1 } }, with: { Self.folds($0, from: 0) })
            await agreement(
                { $0.scan(100) { (sum: Int, value: Int) async throws(Steps<Int>.Fault) -> Int in await Self.later(sum + value) } },
                with: { Self.folds($0, from: 100) }
            )
            await agreement(
                { $0.scan { (sum: Int, value: Int) async throws(Steps<Int>.Fault) -> Int in await Self.later(sum + value) } },
                with: { Self.folds($0, from: 0) }
            )
        }

        @Test
        func `distinct consecutive`() async {
            await agreement({ $0.distinct.consecutive() }, with: { Self.runs($0, by: ==).map { $0[0] } })
            await agreement(
                { $0.distinct.consecutive { $0 / 10 == $1 / 10 } },
                with: { Self.runs($0) { $0 / 10 == $1 / 10 }.map { $0[0] } }
            )
            await agreement(
                { $0.distinct.consecutive { (last: Int, next: Int) async throws(Steps<Int>.Fault) -> Bool in await Self.later(last == next) } },
                with: { Self.runs($0, by: ==).map { $0[0] } }
            )
        }

        @Test(arguments: [0, 1, 2, 3, 10] as [Cardinal])
        func `chunked by count`(count: Cardinal) async {
            let size = max(1, Int(clamping: count))
            let model: ([Int]) -> [[Int]] = { values in
                stride(from: 0, to: values.count, by: size).map { Array(values[$0..<min($0 + size, values.count)]) }
            }
            await agreement({ $0.chunked(count: count) }, with: model, failing: { model($0).filter { $0.count == size } })
        }

        @Test
        func `chunked by neighbours`() async {
            await agreement(
                { $0.chunked { $0 <= $1 } },
                with: { Self.runs($0, by: <=) },
                failing: { Self.runs($0, by: <=).dropLast() }
            )
            await agreement(
                { $0.chunked { (last: Int, next: Int) async throws(Steps<Int>.Fault) -> Bool in await Self.later(last <= next) } },
                with: { Self.runs($0, by: <=) },
                failing: { Self.runs($0, by: <=).dropLast() }
            )
        }

        @Test
        func `chunked on a projected value`() async {
            let model: ([Int]) -> [(Int, [Int])] = { Self.runs($0) { $0 / 10 == $1 / 10 }.map { ($0[0] / 10, $0) } }
            await agreement({ $0.chunked(on: { $0 / 10 }) }, with: model, failing: { model($0).dropLast() }, comparing: ==)
            await agreement(
                { $0.chunked(on: { (value: Int) async throws(Steps<Int>.Fault) -> Int in await Self.later(value / 10) }) },
                with: model,
                failing: { model($0).dropLast() },
                comparing: ==
            )
        }
    }
}
