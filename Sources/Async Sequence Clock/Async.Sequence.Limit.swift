#if Clock && !hasFeature(Embedded)
    import Async_Sequence
    import Clock_Concurrency

    extension Async.Sequence.Limit {
        init<Timer: Clock.`Protocol`>(
            _ measure: Async.Sequence.Measure,
            _ duration: Timer.Duration,
            tolerance: Timer.Duration?,
            clock: Timer
        ) where Timer.Instant == Instant {
            self.init(
                measure,
                duration,
                now: { clock.now },
                sleep: { instant in
                    do { try await clock.sleep(until: instant, tolerance: tolerance) } catch { return false }
                    return true
                }
            )
        }
    }
#endif
