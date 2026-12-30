#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Sequence
    import Benchmark
    import Testing

    struct Ticks: AsyncSequence, Sendable {
        struct Iterator: AsyncIteratorProtocol {
            var left = 3

            mutating func next(
                isolation actor: isolated (any Actor)? = #isolation
            ) async -> Int? {
                guard left > 0 else { return nil }
                left -= 1
                return left
            }
        }

        func makeAsyncIterator() -> Iterator { Iterator() }
    }

    private let numbers = [1, 2, 3]

    extension Allocations {
        @Test
        func `Async.Sequence.Witness is made`() {
            Self.record("Async.Sequence.Witness.init(_:)", expected: 0) {
                Benchmark.consume(Async.Sequence.Witness<Int, Never> { .init { () async -> Int? in nil } })
            }
            Self.record("Async.Sequence.Witness.init(_:transform:)", expected: 1) {
                Benchmark.consume(Async.Sequence.Witness<Int, Never>(Ticks(), transform: { $0 }))
            }
            Self.record("Async.Sequence.Witness.init(_: [Element])", expected: 0) {
                Benchmark.consume(Async.Sequence.Witness<Int, Never>(numbers))
            }
            Self.record("Async.Sequence.Witness.Iterator.init(_:)", expected: 0) {
                Benchmark.consume(Async.Sequence.Witness<Int, Never>.Iterator { () async -> Int? in nil })
            }
        }

        @Test
        func `Async.Sequence.Witness makes its iterators`() {
            let witness = Async.Sequence.Witness<Int, Never>(Ticks(), transform: { $0 })
            Self.record("Async.Sequence.Witness.makeAsyncIterator()", expected: 1) {
                Benchmark.consume(witness.makeAsyncIterator())
            }
        }

        @Test
        func `Async.Sequence.Witness is read`() async {
            let witness = Async.Sequence.Witness<Int, Never>(Ticks(), transform: { $0 })
            var iterator = witness.makeAsyncIterator()
            await Self.record("Async.Sequence.Witness.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await iterator.next(isolation: #isolation))
            }
        }
    }
#endif
