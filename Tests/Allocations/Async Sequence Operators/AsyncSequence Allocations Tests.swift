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
            Self.record("AsyncSequence.map(_: (Element) -> Output)", expected: 0) {
                let map: Async.Sequence.Map<Countdown, Int> = base.map { (value: Int) in value * 2 }
                Benchmark.consume(map)
            }
            Self.record("AsyncSequence.map(_: (Element) async -> Output)", expected: 0) {
                let map: Async.Sequence.Map<Countdown, Int> = base.map { (value: Int) async in value * 2 }
                Benchmark.consume(map)
            }
        }

        @Test
        func `AsyncSequence filters`() {
            let base = Countdown(start: 3)
            Self.record("AsyncSequence.filter(_: (Element) -> Bool)", expected: 0) {
                let filter: Async.Sequence.Filter<Countdown> = base.filter { (value: Int) in value > 1 }
                Benchmark.consume(filter)
            }
            Self.record("AsyncSequence.filter(_: (Element) async -> Bool)", expected: 0) {
                let filter: Async.Sequence.Filter<Countdown> = base.filter { (value: Int) async in value > 1 }
                Benchmark.consume(filter)
            }
        }

        @Test
        func `AsyncSequence compact maps`() {
            let base = Countdown(start: 3)
            Self.record("AsyncSequence.compactMap(_: (Element) -> Output?)", expected: 0) {
                let compact: Async.Sequence.Compact<Async.Sequence.Map<Countdown, Int?>, Int> = base.compactMap { (value: Int) -> Int? in value > 1 ? value : nil }
                Benchmark.consume(compact)
            }
            Self.record("AsyncSequence.compactMap(_: (Element) async -> Output?)", expected: 0) {
                let compact: Async.Sequence.Compact<Async.Sequence.Map<Countdown, Int?>, Int> = base.compactMap { (value: Int) async -> Int? in value > 1 ? value : nil }
                Benchmark.consume(compact)
            }
        }

        @Test
        func `AsyncSequence flat maps`() {
            let base = Countdown(start: 3)
            Self.record("AsyncSequence.flatMap(_: (Element) -> Segment)", expected: 0) {
                let flat: Async.Sequence.Join<Async.Sequence.Map<Countdown, Countdown>> = base.flatMap { (value: Int) in Countdown(start: value) }
                Benchmark.consume(flat)
            }
            Self.record("AsyncSequence.flatMap(_: (Element) async -> Segment)", expected: 0) {
                let flat: Async.Sequence.Join<Async.Sequence.Map<Countdown, Countdown>> = base.flatMap { (value: Int) async in Countdown(start: value) }
                Benchmark.consume(flat)
            }
        }

        @Test
        func `Async.Sequence makes its iterators`() {
            let base = Countdown(start: 3)
            let map: Async.Sequence.Map<Countdown, Int> = base.map { (value: Int) in value * 2 }
            let filter: Async.Sequence.Filter<Countdown> = base.filter { (value: Int) in value > 1 }
            let compact: Async.Sequence.Compact<Async.Sequence.Map<Countdown, Int?>, Int> = base.compactMap { (value: Int) -> Int? in value > 1 ? value : nil }
            let flat: Async.Sequence.Join<Async.Sequence.Map<Countdown, Countdown>> = base.flatMap { (value: Int) in Countdown(start: value) }
            Self.record("Async.Sequence.Map.makeAsyncIterator()", expected: 0) { Benchmark.consume(map.makeAsyncIterator()) }
            Self.record("Async.Sequence.Filter.makeAsyncIterator()", expected: 0) { Benchmark.consume(filter.makeAsyncIterator()) }
            Self.record("Async.Sequence.Compact.makeAsyncIterator()", expected: 0) {
                Benchmark.consume(compact.makeAsyncIterator())
            }
            Self.record("Async.Sequence.Join.makeAsyncIterator()", expected: 0) { Benchmark.consume(flat.makeAsyncIterator()) }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Async.Sequence iterators advance`() async {
            let base = Countdown(start: 3)
            var map = base.map { (value: Int) in value * 2 }.makeAsyncIterator()
            var filter = base.filter { (value: Int) in value > 1 }.makeAsyncIterator()
            var compact = base.compactMap { (value: Int) -> Int? in value > 1 ? value : nil }.makeAsyncIterator()
            var flat = base.flatMap { (value: Int) in Countdown(start: value) }.makeAsyncIterator()
            await Self.record("Async.Sequence.Map.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await map.next())
            }
            await Self.record("Async.Sequence.Filter.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await filter.next())
            }
            await Self.record("Async.Sequence.Compact.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await compact.next())
            }
            await Self.record("Async.Sequence.Join.Iterator.next(isolation:)", expected: 0) {
                Benchmark.consume(await flat.next())
            }
        }
    }
#endif
