#if !hasFeature(Embedded)

    import _Concurrency

    extension Async.Sequence {
        // SAFETY: a demand holds one constant that is Sendable, and its only subclass, Newest, adds one constant that is Sendable too.
        class Demand: @unchecked Sendable {
            final let permit = Permit()

            init() {}
        }
    }

#endif
