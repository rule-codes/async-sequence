#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Broadcast
    import Async_Sequence
    import Benchmark
    import Testing

    extension Allocations {
        @Test
        func `AsyncSequence buffers, shares and samples make no task before a reader comes`() {
            let base = Countdown(start: 3)
            Self.record("AsyncSequence.buffered(_:)", expected: 0) {
                Benchmark.consume(base.buffered(.waiting(2)))
            }
            Self.record("AsyncSequence.shared(start:replay:bound:onLoss:)", expected: 1) {
                Benchmark.consume(base.shared(bound: .unbounded))
            }
            Self.record("AsyncSequence.sampled(on:)", expected: 0) {
                Benchmark.consume(base.sampled(on: base))
            }
        }
    }
#endif
