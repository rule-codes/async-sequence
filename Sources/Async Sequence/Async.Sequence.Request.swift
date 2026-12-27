#if !hasFeature(Embedded)

    import _Concurrency

    extension Async.Sequence {
        final class Request: Demand {
            private let permit = Permit()

            init() {}
        }
    }

    extension Async.Sequence.Request {
        var isShutdown: Bool { permit.isShutdown }

        func signal() { permit.signal() }

        func shutdown() { permit.shutdown() }

        @inline(__always)
        nonisolated(nonsending) func granted() async -> Bool { await permit.granted() }
    }

#endif
