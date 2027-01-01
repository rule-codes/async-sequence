import Async
import Async_Sequence
import Async_Sequence_Operators
import Standard_Library_Extensions_Test_Support
import Testing

enum `Async.Sequence.FlatMap Tests` {}

extension `Async.Sequence.FlatMap Tests` {
    @Suite(.hang)
    struct `Async flat maps preserve segment order and caller isolation` {

        private static func pair(of value: Int) async -> Produce<Int> { Produce([value, value * 10]) }

        @Test
        func `Flat mapping flattens its inner sequences`() async {
            let source = Produce([1, 2, 3])

            let flat = source.flatMap { value in
                Produce([value, value * 10])
            }

            var results: [Int] = []
            for await value in flat {
                results.append(value)
            }

            #expect(results == [1, 10, 2, 20, 3, 30])
        }

        @Test
        func `A closure that awaits flattens its inner sequences in order`() async {
            let flat: Async.Sequence.Join<Async.Sequence.Map<Produce<Int>, Produce<Int>>> = Produce([1, 2]).flatMap { (value: Int) async -> Produce<Int> in
                await Self.pair(of: value)
            }

            var results: [Int] = []
            for await value in flat {
                results.append(value)
            }

            #expect(results == [1, 10, 2, 20])
        }

        @Test
        func `Empty inner sequences produce no elements`() async {
            let source = Produce([1, 2, 3])

            let flat = source.flatMap { _ in
                Produce<Int>([])
            }

            var count = 0
            for await _ in flat {
                count += 1
            }

            #expect(count == 0)
        }

        @Test
        func `Empty base produces empty output`() async {
            let source = Produce<Int>([])

            let flat = source.flatMap { value in
                Produce([value])
            }

            var count = 0
            for await _ in flat {
                count += 1
            }

            #expect(count == 0)
        }

        @Test
        func `Single element inner sequences act like map`() async {
            let source = Produce([1, 2, 3])

            let flat = source.flatMap { value in
                Produce([value * 5])
            }

            var results: [Int] = []
            for await value in flat {
                results.append(value)
            }

            #expect(results == [5, 10, 15])
        }

        @Test
        func `FlatMap chains with filter`() async {
            let source = Produce([1, 2, 3])

            let pipeline =
                source
                .flatMap { Produce([$0, $0 * 10]) }
                .filter { $0 > 5 }

            var results: [Int] = []
            for await value in pipeline {
                results.append(value)
            }

            #expect(results == [10, 20, 30])
        }

        @Test
        func `Sync closure joins a concrete map`() async {
            let source = Produce([1, 2, 3])
            let flat = source.flatMap { Produce([$0]) }

            #expect(type(of: flat) == Async.Sequence.Join<Async.Sequence.Map<Produce<Int>, Produce<Int>>>.self)
        }

    }
}
