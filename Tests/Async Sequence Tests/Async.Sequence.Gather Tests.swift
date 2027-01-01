#if Clock
    import Async_Sequence_Clock
    import Async_Sequence_Operators
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `Async.Sequence.Gather Tests` {
        var base = Driven<Int>()
        let clock = Alarm()

        func give(_ value: Int) async {
            let pulls = max(base.control.pulls, 1)
            await base.control.pulled(pulls)
            base.control.give(.value(value))
            await base.control.pulled(pulls + 1)
        }

        func aroundTheLimit() async {
            await give(1)
            await clock.advance(by: .milliseconds(1_999))
            await give(2)
            await clock.advance(by: .milliseconds(1))
            await give(3)
            await clock.advance(by: .milliseconds(2_001))
            await give(4)
            base.control.give(.end)
        }

        func reading<Output: AsyncSequence & Sendable>(
            _ output: Output
        ) -> Task<Outcome<Output.Element, Output.Failure>, Never> where Output.Element: Sendable {
            Task { await Outcome(output) }
        }

        func rest() async {
            await base.control.stopped()
            await clock.sleepers.idle()
        }

        @Test
        func `A pause gives the last element, and starts again at each element`() async throws {
            let reader = reading(base.debounced(for: .seconds(2), clock: clock))
            await give(1)
            await clock.advance(by: .milliseconds(1_999))
            await give(2)
            await clock.advance(by: .milliseconds(1_999))
            await give(3)
            await clock.advance(by: .seconds(2))
            await give(4)
            await clock.advance(by: .milliseconds(2_001))
            await give(5)
            base.control.give(.end)
            let outcome = await reader.value
            #expect(outcome.values == [3, 4, 5] && outcome.failures.isEmpty && outcome.late == 0)
            await rest()
        }

        @Test
        func `A stretch gives its first element`() async throws {
            let reader = reading(base.throttled(for: .seconds(2), clock: clock, keeping: .first))
            await aroundTheLimit()
            let outcome = await reader.value
            #expect(outcome.values == [1, 3, 4] && outcome.failures.isEmpty && outcome.late == 0)
            await rest()
        }

        @Test
        func `A stretch gives its last element`() async throws {
            let reader = reading(base.throttled(for: .seconds(2), clock: clock, keeping: .last))
            await aroundTheLimit()
            let outcome = await reader.value
            #expect(outcome.values == [2, 3, 4] && outcome.failures.isEmpty && outcome.late == 0)
            await rest()
        }

        @Test
        func `A stretch gives one value reduced from all its elements`() async throws {
            let reader = reading(base.throttled(for: .seconds(2), clock: clock) { ($0 ?? "") + "\($1)" })
            await aroundTheLimit()
            let outcome = await reader.value
            #expect(outcome.values == ["12", "3", "4"] && outcome.failures.isEmpty && outcome.late == 0)
            await rest()
        }

        @Test
        func `A piece ends by time, counted from its first element`() async throws {
            let reader = reading(base.chunked(for: .seconds(2), clock: clock))
            await aroundTheLimit()
            let outcome = await reader.value
            #expect(outcome.values == [[1, 2], [3], [4]] && outcome.failures.isEmpty && outcome.late == 0)
            await rest()
        }

        @Test
        func `A piece ends by a signal, and never empty`() async {
            let signal = Driven<Int>()
            let reader = reading(base.chunked(until: signal))
            await give(1)
            await give(2)
            signal.control.give(.value(0))
            await signal.control.pulled(2)
            await give(3)
            signal.control.give(.value(0))
            await signal.control.pulled(3)
            signal.control.give(.value(0))
            await signal.control.pulled(4)
            await give(4)
            signal.control.give(.end)
            await signal.control.stopped()
            await give(5)
            base.control.give(.end)
            let outcome = await reader.value
            #expect(outcome.values == [[1, 2], [3], [4, 5]] && outcome.failures.isEmpty && outcome.late == 0)
        }

        @Test
        func `A piece ends by count, time or signal, whichever comes first`() async throws {
            let signal = Driven<Int>()
            let reader = reading(base.chunked(count: 2, for: .seconds(2), clock: clock, until: signal))
            await give(1)
            await clock.advance(by: .seconds(1))
            await give(2)
            await give(3)
            await clock.advance(by: .milliseconds(1_999))
            await give(4)
            await give(5)
            await clock.advance(by: .seconds(2))
            await give(6)
            signal.control.give(.value(0))
            await signal.control.pulled(2)
            await give(7)
            base.control.give(.end)
            let outcome = await reader.value
            #expect(outcome.values == [[1, 2], [3, 4], [5], [6], [7]] && outcome.failures.isEmpty && outcome.late == 0)
            await signal.control.stopped()
            await rest()
        }

        @Test
        func `The beats of an interval can end the pieces`() async throws {
            let metronome = Metronome()
            let beats = try #require(Async.Sequence.Interval(every: Ticks(count: 2), clock: metronome))
            let reader = reading(base.chunked(until: beats.source()))
            await metronome.sleeping()
            await give(1)
            await metronome.advance(1)
            await give(2)
            await metronome.advance(1)
            await metronome.sleeping()
            await give(3)
            base.control.give(.end)
            let outcome = await reader.value
            #expect(outcome.values == [[1, 2], [3]] && outcome.failures.isEmpty && outcome.late == 0)
            await metronome.sleepers.idle()
        }

        @Test(arguments: [false, true])
        func `An error comes out once, and the element still held does not`(isCancelled: Bool) async throws {
            func check<Output: Equatable & Sendable>(
                _ operate: (Self) -> Async.Sequence.Gather<Driven<Int>, Output>,
                gives values: [Output]
            ) async throws {
                let test = Self()
                let reader = test.reading(operate(test))
                await test.give(1)
                if isCancelled { reader.cancel() } else { test.base.control.give(.failure("source")) }
                let outcome = await reader.value
                #expect(outcome.failures == (isCancelled ? [] : [.failed("source")]) && outcome.late == 0)
                #expect(isCancelled || outcome.values == values)
                await test.rest()
            }
            try await check({ $0.base.debounced(for: .seconds(2), clock: $0.clock) }, gives: [])
            try await check({ $0.base.throttled(for: .seconds(2), clock: $0.clock, keeping: .first) }, gives: [1])
            try await check({ $0.base.throttled(for: .seconds(2), clock: $0.clock, keeping: .last) }, gives: [])
            try await check({ $0.base.throttled(for: .seconds(2), clock: $0.clock) { ($0 ?? 0) + $1 } }, gives: [])
            try await check({ $0.base.chunked(for: .seconds(2), clock: $0.clock) }, gives: [])
            try await check({ $0.base.chunked(until: Driven<Int>()) }, gives: [])
        }

        @Test
        func `An error of the signal comes out too`() async throws {
            let signal = Driven<Int>()
            let reader = reading(base.chunked(for: .seconds(2), clock: clock, until: signal))
            await give(1)
            signal.control.give(.failure("signal"))
            let outcome = await reader.value
            #expect(outcome.values.isEmpty && outcome.failures == [.failed("signal")] && outcome.late == 0)
            await rest()
        }

        @Test
        func `Time runs on while a slow reader works, and the source waits once a second output is due`() async throws {
            var iterator = base.chunked(for: .seconds(2), clock: clock).makeAsyncIterator()
            let start = Task {
                await give(1)
                await clock.advance(by: .seconds(2))
            }
            #expect(try await iterator.next() == [1])
            await start.value
            await give(2)
            await give(3)
            await clock.advance(by: .seconds(2))
            await give(4)
            await clock.advance(by: .seconds(2))
            base.control.give(.value(5))
            #expect(base.control.pulls == 5)
            #expect(try await iterator.next() == [2, 3])
            #expect(try await iterator.next() == [4])
            await base.control.pulled(6)
            base.control.give(.end)
            #expect(try await iterator.next() == [5])
            #expect(try await iterator.next() == nil)
            await rest()
        }

        @Test
        func `A clock with another duration can be used`() async {
            let metronome = Metronome()
            let reader = reading(base.debounced(for: Ticks(count: 3), clock: metronome))
            await give(1)
            await metronome.advance(2)
            await give(2)
            await metronome.advance(3)
            await give(3)
            base.control.give(.end)
            let outcome = await reader.value
            #expect(outcome.values == [2, 3])
            await metronome.sleepers.idle()
        }

        @Test(.hang)
        func `The pause runs also when the first element comes before the timer waits`() async throws {
            for _ in 0..<5_000 {
                var iterator = Driven<Int>(.value(1)).debounced(for: .seconds(1), clock: Clock.Immediate()).makeAsyncIterator()
                #expect(try await iterator.next() == 1)
            }
        }

        @Test
        func `A pause may end at the last instant of a clock, and one past it stops the program`() async {
            let clock = Clock.Immediate(now: Clock.Immediate().now.advanced(by: .seconds(Int64.max - 1)))
            #expect(await Outcome(Produce([1]).debounced(for: .seconds(1), clock: clock)).values == [1])
            await #expect(processExitsWith: .failure) {
                let clock = Clock.Immediate(now: Clock.Immediate().now.advanced(by: .seconds(Int64.max)))
                _ = await Outcome(Produce([1]).debounced(for: .seconds(1), clock: clock))
            }
        }

        @Test
        func `Each element that comes after a pause has a time of its own`() async throws {
            var iterator = base.debounced(for: .seconds(2), clock: clock).makeAsyncIterator()
            for value in 1...5 {
                let pause = Task {
                    await give(value)
                    await clock.advance(by: .seconds(2))
                }
                #expect(try await iterator.next() == value)
                await pause.value
            }
        }

        @Test(arguments: [true, false])
        func `Time and signal wait their turn while an element is being added`(isCancelled: Bool) async {
            for _ in 0..<50 {
                let (base, signal) = (Driven<Int>(.value(1)), Driven<Int>())
                let (adding, sleeping) = (Driven<Int>(isDeaf: true), Driven<Int>(isDeaf: true))
                let gather = Async.Sequence.Gather<Driven<Int>, [Int]>(
                    base: base,
                    limit: Async.Sequence.Limit(.stretch, .zero, tolerance: nil, clock: Hand(sleeping: sleeping.control)),
                    until: signal
                ) { held, element in
                    if element == 2 { _ = await adding.control.take() }
                    held = (held ?? []) + [element]
                    return false
                }
                let reader = reading(gather)
                await sleeping.control.pulled(1)
                base.control.give(.value(2))
                await adding.control.pulled(1)
                sleeping.control.give(.end)
                signal.control.give(.failure("signal"))
                await signal.control.stopped()
                if isCancelled { reader.cancel() } else { adding.control.give(.end) }
                let outcome = await reader.value
                #expect(outcome.failures == (isCancelled ? [] : [.failed("signal")]) && outcome.late == 0)
                if isCancelled { adding.control.give(.end) }
                sleeping.control.give(.end)
                await base.control.stopped()
            }
        }

        @Test
        func `A signal that fails while an element is being added does not hold up a cancelled reader`() async {
            let (signal, adding) = (Driven<Int>(), Driven<Int>(isDeaf: true))
            let gather = Async.Sequence.Gather<Driven<Int>, Int>(
                base: base,
                limit: Async.Sequence.Limit<Metronome>?.none,
                until: signal
            ) { held, element in
                _ = await adding.control.take()
                held = element
                return true
            }
            let reader = reading(gather)
            base.control.give(.value(1))
            await adding.control.pulled(1)
            signal.control.give(.failure("signal"))
            await signal.control.stopped()
            reader.cancel()
            let outcome = await reader.value
            #expect(outcome.values.isEmpty && outcome.failures.isEmpty && outcome.late == 0)
            adding.control.give(.end)
            await base.control.stopped()
        }

        @Test
        func `A clock that ignores a cancellation gives nothing afterwards`() async {
            let sleeping = Driven<Int>(isDeaf: true)
            let reader = reading(base.debounced(for: .zero, clock: Hand(sleeping: sleeping.control)))
            base.control.give(.value(1))
            await sleeping.control.pulled(1)
            reader.cancel()
            let outcome = await reader.value
            #expect(outcome.values.isEmpty && outcome.late == 0)
            sleeping.control.give(.end)
            await base.control.stopped()
        }

        @Test
        func `No element is lost or moved when time and count race`() async {
            for _ in 0..<3 {
                let pieces = Produce(Array(0..<500)).chunked(count: 3, for: .seconds(1), clock: Clock.Immediate())
                let outcome = await Outcome(pieces)
                #expect(outcome.values.flatMap { $0 } == Array(0..<500))
                #expect(outcome.values.allSatisfy { (1...3).contains($0.count) })
            }
        }

        @Test
        func `A cancelled reader returns at once, also when the source ignores its cancellation`() async throws {
            func check<Output: Sendable>(_ operate: (Self) -> Async.Sequence.Gather<Driven<Int>, Output>) async throws {
                let test = Self(base: Driven(isDeaf: true))
                let reader = test.reading(operate(test))
                await test.give(1)
                reader.cancel()
                let outcome = await reader.value(while: [test.base.control])
                #expect(outcome.failures.isEmpty && outcome.late == 0)
                await test.rest()
            }
            try await check { $0.base.debounced(for: .seconds(2), clock: $0.clock) }
            try await check { $0.base.throttled(for: .seconds(2), clock: $0.clock, keeping: .first) }
            try await check { $0.base.throttled(for: .seconds(2), clock: $0.clock, keeping: .last) }
            try await check { $0.base.throttled(for: .seconds(2), clock: $0.clock) { ($0 ?? 0) + $1 } }
            try await check { $0.base.chunked(for: .seconds(2), clock: $0.clock) }
            try await check { $0.base.chunked(until: Driven<Int>()) }
            try await check { $0.base.chunked(for: .seconds(2), clock: $0.clock, until: Driven<Int>()) }
        }

        @Test(arguments: [true, false])
        func `The end and the error of the source come out at once beside a signal that ignores its cancellation`(isEnd: Bool) async throws {
            let signal = Driven<Int>(isDeaf: true)
            let reader = reading(base.chunked(for: .seconds(2), clock: clock, until: signal))
            await signal.control.pulled(1)
            await give(1)
            base.control.give(isEnd ? .end : .failure("source"))
            let outcome = await reader.value(while: [signal.control])
            #expect(outcome.values == (isEnd ? [[1]] : []) && outcome.late == 0)
            #expect(outcome.failures == (isEnd ? [] : [.failed("source")]))
            await rest()
        }

        @Test
        func `The error of a signal comes out at once beside a source that ignores its cancellation`() async throws {
            let (test, signal) = (Self(base: Driven(isDeaf: true)), Driven<Int>())
            let reader = test.reading(test.base.chunked(for: .seconds(2), clock: test.clock, until: signal))
            await test.give(1)
            signal.control.give(.failure("signal"))
            let outcome = await reader.value(while: [test.base.control])
            #expect(outcome.values.isEmpty && outcome.failures == [.failed("signal")] && outcome.late == 0)
            await signal.control.stopped()
            await test.rest()
        }
    }
#endif
