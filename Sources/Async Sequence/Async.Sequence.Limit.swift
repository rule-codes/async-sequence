#if !hasFeature(Embedded)

    import _Concurrency

    extension Async.Sequence {
        package struct Limit<Instant: InstantProtocol>: Sendable {
            let measure: Measure
            let duration: Instant.Duration
            let now: @Sendable () -> Instant
            let sleep: @Sendable (Instant) async -> Bool

            package init(
                _ measure: Measure,
                _ duration: Instant.Duration,
                now: @escaping @Sendable () -> Instant,
                sleep: @escaping @Sendable (Instant) async -> Bool
            ) {
                self.measure = measure
                self.duration = duration
                self.now = now
                self.sleep = sleep
            }
        }
    }

#endif
