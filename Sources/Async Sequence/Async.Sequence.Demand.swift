#if !hasFeature(Embedded)

    import _Concurrency

    extension Async.Sequence {
        protocol Demand: AnyObject, Sendable {
            func signal()

            nonisolated(nonsending) func granted() async -> Bool
        }
    }

#endif
