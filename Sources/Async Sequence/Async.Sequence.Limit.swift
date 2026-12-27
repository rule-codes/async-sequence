#if !hasFeature(Embedded)

    package import _Concurrency

    extension Async.Sequence {
        package struct Limit<Timer: _Concurrency::Clock>: Sendable {
            let measure: Measure
            let duration: Timer.Duration
            let tolerance: Timer.Duration?
            let clock: Timer

            package init(_ measure: Measure, _ duration: Timer.Duration, tolerance: Timer.Duration?, clock: Timer) {
                self.measure = measure
                self.duration = duration
                self.tolerance = tolerance
                self.clock = clock
            }
        }
    }

    extension Async.Sequence.Limit {
        var deadline: Timer.Instant { clock.now.advanced(by: duration) }

        func isPast(_ deadline: Timer.Instant) -> Bool { deadline <= clock.now }

        func sleep(_ deadline: Timer.Instant) async -> Bool {
            do { try await clock.sleep(until: deadline, tolerance: tolerance) } catch { return false }
            return true
        }
    }

#endif
