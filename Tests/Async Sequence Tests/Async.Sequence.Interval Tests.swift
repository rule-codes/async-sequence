#if Clock
    import Async_Sequence_Clock
    import Async_Sequence_Operators
    import Testing

    @Suite
    struct `Async.Sequence.Interval Tests` {
        let metronome = Metronome()

        func beats(_ missed: Async.Sequence.Missed) -> Async.Sequence.Interval<Metronome> {
            Async.Sequence.Interval(every: Ticks(count: 10), clock: metronome, missed: missed)
        }

        @Test
        func `Each beat gives its own instant`() async {
            let beats = beats(.skipped)
            let reader = Task {
                var iterator = beats.makeAsyncIterator()
                return [await iterator.next()?.tick, await iterator.next()?.tick, await iterator.next()?.tick]
            }
            for step in [10, 13, 7] {
                await metronome.sleeping()
                await metronome.advance(step)
            }
            #expect(await reader.value == [10, 20, 30])
        }

        @Test
        func `Beats the reader was too slow for are skipped, and the others keep their place`() async throws {
            #expect(try await late(.skipped) == [10, 40, 50])
        }

        @Test
        func `Beats the reader was too slow for are given at once when asked`() async throws {
            #expect(try await late(.given) == [10, 20, 30, 40, 50])
        }

        func late(_ missed: Async.Sequence.Missed) async throws -> [Int] {
            let clock = Clock.Immediate()
            let start = clock.now
            var iterator = Async.Sequence.Interval(every: .seconds(10), clock: clock, missed: missed).makeAsyncIterator()
            var ticks: [Int] = []
            while (ticks.last ?? 0) < 50, let beat = await iterator.next() {
                ticks.append(Int(start.duration(to: beat) / .seconds(1)))
                if ticks.count == 1 { try await clock.sleep(for: .seconds(25)) }
            }
            return ticks
        }

        @Test
        func `A beat that is due when it is asked for is given`() async throws {
            let clock = Clock.Immediate()
            let start = clock.now
            var iterator = Async.Sequence.Interval(every: .seconds(10), clock: clock).makeAsyncIterator()
            #expect(await iterator.next() == start.advanced(by: .seconds(10)))
            try await clock.sleep(for: .seconds(10))
            #expect(await iterator.next() == start.advanced(by: .seconds(20)))
            #expect(clock.now == start.advanced(by: .seconds(20)))
        }

        @Test
        func `Cancellation ends the beats while the clock sleeps`() async {
            let beats = beats(.given)
            let reader = Task { await Outcome(beats) }
            await metronome.sleeping()
            reader.cancel()
            let outcome = await reader.value
            #expect(outcome.values.isEmpty && outcome.late == 0 && metronome.suspensions.isEmpty)
        }
    }
#endif
