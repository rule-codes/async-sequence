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
            var beat = last ?? now
            var step = base.duration
            while true {
                beat = beat.advanced(by: step)
                guard base.missed == .skipped, beat < now else { break }
                step = base.missed(from: beat, to: now)
            }
            last = beat
            do { try await base.clock.sleep(until: beat, tolerance: base.tolerance) } catch { return nil }
            return beat
        }
    }

    extension Async.Sequence.Interval.Iterator: Swift.Sendable where Timer: Swift.Sendable {}
    extension Async.Sequence.Interval.Iterator: Swift.Equatable where Timer: Swift.Equatable {}
#endif
