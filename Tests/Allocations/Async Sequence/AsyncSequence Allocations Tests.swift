#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Sequence
    import Benchmark
    import Testing

    struct Countdown: AsyncSequence, Sendable {
        let start: Int

        struct Iterator: AsyncIteratorProtocol {
            var current: Int

            mutating func next() async -> Int? {
                guard current > 0 else { return nil }
                defer { current -= 1 }
                return current
            }
        }

        func makeAsyncIterator() -> Iterator {
            Iterator(current: start)
        }
    }

    extension Allocations {
        @Test
        func `AsyncSequence maps`() {
            let base = Countdown(start: 3)
            Self.record("AsyncSequence.map(_:)", expected: 0) {
                let map: Async.Sequence.Map<Countdown, Int> = base.map { (value: Int) in value * 2 }
                Benchmark.consume(map)
            }
            Self.record("AsyncSequence.map(_:)", expected: 0) {
                let map: Async.Sequence.Map<Countdown, Int> = base.map { (value: Int) async in value * 2 }
                Benchmark.consume(map)
            }
        }

        @Test
        func `AsyncSequence filters`() {
            let base = Countdown(start: 3)
            Self.record("AsyncSequence.filter(_:)", expected: 0) {
                let filter: Async.Sequence.Filter<Countdown> = base.filter { (value: Int) in value > 1 }
                Benchmark.consume(filter)
            }
            Self.record("AsyncSequence.filter(_:)", expected: 0) {
                let filter: Async.Sequence.Filter<Countdown> = base.filter { (value: Int) async in value > 1 }
                Benchmark.consume(filter)
            }
        }

        @Test
        func `AsyncSequence compact maps`() {
            let base = Countdown(start: 3)
            Self.record("AsyncSequence.compactMap(_:)", expected: 0) {
                let compact: Async.Sequence.CompactMap<Countdown, Int> = base.compactMap { (value: Int) -> Int? in value > 1 ? value : nil }
                Benchmark.consume(compact)
            }
            Self.record("AsyncSequence.compactMap(_:)", expected: 0) {
                let compact: Async.Sequence.CompactMap<Countdown, Int> = base.compactMap { (value: Int) async -> Int? in value > 1 ? value : nil }
                Benchmark.consume(compact)
            }
        }

        @Test
        func `AsyncSequence flat maps`() {
            let base = Countdown(start: 3)
            Self.record("AsyncSequence.flatMap(_:)", expected: 0) {
                let flat: Async.Sequence.FlatMap<Countdown, Countdown> = base.flatMap { (value: Int) in Countdown(start: value) }
                Benchmark.consume(flat)
            }
            Self.record("AsyncSequence.flatMap(_:)", expected: 0) {
                let flat: Async.Sequence.FlatMap<Countdown, Countdown> = base.flatMap { (value: Int) async in Countdown(start: value) }
                Benchmark.consume(flat)
            }
        }

        @Test
        func `Async.Sequence makes its iterators`() {
            let base = Countdown(start: 3)
            let map: Async.Sequence.Map<Countdown, Int> = base.map { (value: Int) in value * 2 }
            let filter: Async.Sequence.Filter<Countdown> = base.filter { (value: Int) in value > 1 }
            let compact: Async.Sequence.CompactMap<Countdown, Int> = base.compactMap { (value: Int) -> Int? in value > 1 ? value : nil }
            let flat: Async.Sequence.FlatMap<Countdown, Countdown> = base.flatMap { (value: Int) in Countdown(start: value) }
            Self.record("Async.Sequence.Map.makeAsyncIterator()", expected: 0) { Benchmark.consume(map.makeAsyncIterator()) }
            Self.record("Async.Sequence.Filter.makeAsyncIterator()", expected: 0) { Benchmark.consume(filter.makeAsyncIterator()) }
            Self.record("Async.Sequence.CompactMap.makeAsyncIterator()", expected: 0) {
                Benchmark.consume(compact.makeAsyncIterator())
            }
            Self.record("Async.Sequence.FlatMap.makeAsyncIterator()", expected: 0) { Benchmark.consume(flat.makeAsyncIterator()) }
        }
    }
#endif
