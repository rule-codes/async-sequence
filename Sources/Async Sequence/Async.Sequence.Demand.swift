#if !hasFeature(Embedded)

    import _Concurrency

    extension Async.Sequence {
        protocol Demand: AnyObject, Sendable {
            var isShutdown: Bool { get }

            func signal()

            func shutdown()

            nonisolated(nonsending) func granted() async -> Bool
        }
    }

#endif
