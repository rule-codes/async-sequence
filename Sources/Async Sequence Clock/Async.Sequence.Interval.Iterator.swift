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
            var beat = base.beat(base.duration, after: last ?? now)
            if base.missed == .skipped {
                while beat < now { beat = base.beat(base.missed(from: beat, to: now), after: beat) }
            }
            last = beat
            do { try await base.clock.sleep(until: beat, tolerance: base.tolerance) } catch { return nil }
            return beat
        }
    }
#endif
