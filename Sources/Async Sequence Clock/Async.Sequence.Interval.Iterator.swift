#if Clock && !hasFeature(Embedded)
    public import Async_Sequence
    import Clock_Concurrency

    extension Async.Sequence.Interval {
        // swift-linter:disable:next domain nesting depth
        // REASON: a sequence's iterator is the AsyncIteratorProtocol half of the AsyncSequence it is nested in.
        public struct Iterator {
            let base: Async.Sequence.Interval<Timer>
            var last: Timer.Instant?

            init(base: Async.Sequence.Interval<Timer>) {
                self.base = base
            }
        }
    }

    extension Async.Sequence.Interval.Iterator: AsyncIteratorProtocol {
        public mutating func next(
            isolation actor: isolated (any Actor)? = #isolation
        ) async -> Timer.Instant? {
            let now = base.clock.now
            var beat = (last ?? now).advanced(by: base.duration)
            if base.missed == .skipped, beat < now {
                beat = beat.advanced(by: base.duration * Int(beat.duration(to: now) / base.duration))
                while beat < now { beat = beat.advanced(by: base.duration) }
            }
            last = beat
            do { try await base.clock.sleep(until: beat, tolerance: base.tolerance) } catch { return nil }
            return beat
        }
    }
#endif
